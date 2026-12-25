"""Run every saved answer and compare its rows with the human-written control query.

Run from the repo folder, with the databases started (docker compose up -d --wait):
  python src/check_answers.py --test
  python src/check_answers.py
  python src/check_answers.py --questions E5 --databases mysql

--test reads results/test instead of results/raw.
Results go to results/metrics/accuracy.csv. Look at every "check" and "blocked" answer
yourself and write your decision in the your_decision column. It is kept on later runs.

Verdicts:
  correct   same rows as the control
  wrong     different rows, or the wrong order when the question asks for an order
  error     the database rejected the query
  timeout   still running after TIMEOUT_SECONDS
  check     a person has to decide, see the note
  blocked   not run, because it might change the data
"""
import argparse
import csv
import json
import os
import re
import secrets
import subprocess
import sys
from collections import Counter
from decimal import Decimal, InvalidOperation
from itertools import islice, product
from pathlib import Path

import psycopg
import pymysql
from dotenv import load_dotenv

# Settings

TIMEOUT_SECONDS = 300
MAX_ROWS = 500_000
DB_NAME = "academic_marks_db"
READ_ONLY_USER = "answer_checker"

# Questions that ask for an order, and which columns of the CONTROL query decide it
# (1 = first column). Keep the control's columns in the order the question lists them.
ORDER_COLUMNS = {
    "P2": [2],     # minimum mark
    "P4": [3],     # number of enrolments
    "P6": [1, 2],  # subject name, coursework name
}

REPO = Path(__file__).resolve().parent.parent
OUTPUT = REPO / "results" / "metrics" / "accuracy.csv"
COLUMNS = ["folder", "question", "database", "model", "run", "verdict",
           "answer_rows", "control_rows", "note", "your_decision"]
FILE_NAME = re.compile(r"([PE][1-6])_(mysql|postgresql|mongodb)_(\w+)_run(\d+)\.txt")


class QueryError(Exception):
    """The database rejected the query."""


class QueryTimeout(Exception):
    """The query took longer than TIMEOUT_SECONDS."""


class NeedsPerson(Exception):
    """The query can't be judged automatically. args[0] is the verdict, args[1] the note."""


# Get the query out of the answer

def extract_query(text):
    """Remove ``` fences and "use database" lines. Returns the query and any notes."""
    notes = []
    blocks = re.findall(r"```[^\n]*\n(.*?)```", text, flags=re.DOTALL)
    if blocks:
        notes.append("had a code fence")
        if len(blocks) > 1:
            notes.append(f"had {len(blocks)} code blocks, used the first")
        text = blocks[0]
    text = re.sub(rf"^\s*use\s+{DB_NAME}\s*;?\s*$", "", text, flags=re.M | re.I)
    return text.strip(), notes


# Run a query on each database
# The SQL databases use a login that can only read. MongoDB has no logins in this
# setup, so its answers are scanned first, and the data is checked after each one.

class MySQL:
    def __init__(self):
        password = secrets.token_hex(16)
        admin = self.connect("root", os.environ["MYSQL_ROOT_PASSWORD"])
        with admin.cursor() as cur:
            cur.execute(f"CREATE USER IF NOT EXISTS {READ_ONLY_USER}@'%%' IDENTIFIED BY %s", (password,))
            cur.execute(f"ALTER USER {READ_ONLY_USER}@'%%' IDENTIFIED BY %s", (password,))
            cur.execute(f"GRANT SELECT ON {DB_NAME}.* TO {READ_ONLY_USER}@'%'")
        admin.close()
        self.password = password

    def connect(self, user, password):
        return pymysql.connect(host="127.0.0.1", port=3307, user=user, password=password,
                               database=DB_NAME, cursorclass=pymysql.cursors.SSCursor,
                               read_timeout=TIMEOUT_SECONDS + 30)

    def run(self, query):
        con = self.connect(READ_ONLY_USER, self.password)
        try:
            cur = con.cursor()
            cur.execute(f"SET SESSION max_execution_time = {TIMEOUT_SECONDS * 1000}")
            cur.execute(query)
            if not cur.description:
                raise QueryError("the query returned no table")
            return [c[0] for c in cur.description], cur.fetchmany(MAX_ROWS + 1)
        except pymysql.MySQLError as error:
            # 3024 = MySQL's own time limit, 2013 = no reply before read_timeout
            if error.args and error.args[0] in (3024, 2013):
                raise QueryTimeout from None
            raise QueryError(str(error)) from None
        finally:
            if con._result:
                con._result.unbuffered_active = False  # don't wait for rows we didn't read
            con._force_close()


class PostgreSQL:
    def __init__(self):
        password = secrets.token_hex(16)  # only 0-9 and a-f, so safe to put in the SQL
        with self.connect("postgres", os.environ["POSTGRES_PASSWORD"]) as admin:
            if not admin.execute("SELECT 1 FROM pg_roles WHERE rolname = %s", (READ_ONLY_USER,)).fetchone():
                admin.execute(f"CREATE ROLE {READ_ONLY_USER} LOGIN")
            admin.execute(f"ALTER ROLE {READ_ONLY_USER} PASSWORD '{password}'")
            admin.execute(f"GRANT USAGE ON SCHEMA public TO {READ_ONLY_USER}")
            admin.execute(f"GRANT SELECT ON ALL TABLES IN SCHEMA public TO {READ_ONLY_USER}")
        self.password = password

    def connect(self, user, password):
        return psycopg.connect(host="127.0.0.1", port=5433, user=user, password=password,
                               dbname=DB_NAME, connect_timeout=10)

    def run(self, query):
        con = self.connect(READ_ONLY_USER, self.password)
        try:
            con.execute(f"SET statement_timeout = {TIMEOUT_SECONDS * 1000}")
            cur = con.cursor()
            rows = list(islice(cur.stream(query), MAX_ROWS + 1))
            if not cur.description:
                raise QueryError("the query returned no table")
            return [c.name for c in cur.description], rows
        except psycopg.errors.QueryCanceled:
            raise QueryTimeout from None
        except psycopg.Error as error:
            raise QueryError(str(error)) from None
        finally:
            con.close()


class MongoDB:
    # Commands that could change data, or reach outside the query itself
    UNSAFE = re.compile(
        r"\$(out|merge)\b"
        r"|\b(insert\w*|update\w*|delete\w*|remove\w*|replaceOne|drop\w*|create\w*|rename\w*"
        r"|bulkWrite|findOneAnd\w*|findAndModify|save|runCommand|adminCommand|getSiblingDB"
        r"|getMongo|Mongo|connect|eval|Function|load|require|import)\s*\("
        r"|\b(process|globalThis|constructor|__proto__|child_process)\b"
        r"|[\w)\]]\s*\[\s*[\"'`]"  # db["name"] could hide a command
        r"|\\u|\\x", re.I)

    def __init__(self):
        self.fingerprint = self.data_fingerprint()

    def mongosh(self, script):
        """Run a script with mongosh inside the container."""
        return subprocess.run(
            ["docker", "compose", "exec", "-T", "mongodb", "sh", "-c",
             f'timeout {TIMEOUT_SECONDS} mongosh --quiet {DB_NAME} --eval "$(cat)"'],
            input=script, capture_output=True, text=True, encoding="utf-8", cwd=REPO)

    def data_fingerprint(self):
        """A short code that changes if anything in the database changes."""
        done = self.mongosh("print(db.runCommand({ dbHash: 1 }).md5)")
        if done.returncode != 0 or not done.stdout.strip():
            sys.exit(f"Can't reach MongoDB. Are the databases started?\n{done.stderr[:500]}")
        return done.stdout.strip()

    def run(self, query):
        unsafe = self.UNSAFE.search(query)
        if unsafe:
            raise NeedsPerson("blocked", f"contains {unsafe.group(0).strip()!r}, so it was not run")
        starts = [m.start() for m in re.finditer(r"^db\.", query, flags=re.M)]
        if not starts:
            raise NeedsPerson("check", "no line starts with db. so run it by hand")
        # Keep the result of the last db. command, then print its rows as JSON
        done = self.mongosh(
            query[:starts[-1]] + "const result__ = " + query[starts[-1]:] + "\n;"
            "print('ROWS' + EJSON.stringify(result__ && result__.toArray ? result__.toArray() : result__))")
        if self.data_fingerprint() != self.fingerprint:
            sys.exit("STOPPED: this answer changed the MongoDB data. Rebuild and reload it "
                     "(README steps 4 and 5) before you continue.")
        if done.returncode == 124:
            raise QueryTimeout
        if done.returncode != 0:
            raise QueryError((done.stderr.strip() or done.stdout.strip())[:300])
        line = next((x for x in done.stdout.splitlines() if x.startswith("ROWS")), "ROWS")[4:]
        if not line.startswith(("[", "{")):
            raise NeedsPerson("check", "ran, but returned no list of rows, so run it by hand")
        data = json.loads(line)
        rows = [flatten(d) if isinstance(d, dict) else {"value": d}
                for d in (data if isinstance(data, list) else [data])]
        names = list(dict.fromkeys(name for row in rows for name in row))
        return names, [tuple(row.get(name) for name in names) for row in rows]


def flatten(document, prefix=""):
    """Turn {_id: {a: 1}, n: 2} into {"_id.a": 1, "n": 2}, and unwrap numbers and dates."""
    flat = {}
    for name, value in document.items():
        if isinstance(value, dict):
            if len(value) == 1 and next(iter(value)).startswith("$"):
                key, inner = next(iter(value.items()))
                flat[prefix + name] = Decimal(inner) if key.startswith("$number") else inner
            else:
                flat.update(flatten(value, f"{prefix}{name}."))
        else:
            flat[prefix + name] = value
    return flat


# compare answer with control TODO: write human written controls

def clean(value):
    """Make equal values look equal, such as 80, 80.0 and Decimal("80.00")."""
    if isinstance(value, bool):
        value = int(value)
    if isinstance(value, (int, float, Decimal)):
        try:
            return round(Decimal(str(value)), 4).normalize() + 0
        except InvalidOperation:  # NaN or infinity
            return str(value)
    if value is None or isinstance(value, str):
        return value
    if isinstance(value, (list, dict)):
        return json.dumps(value, sort_keys=True, default=str)
    return str(value)


def compare(question, control, answer):
    """Returns (verdict, note). Column names never decide the verdict."""
    control_names, control_rows = control
    names, rows = answer
    if not control_rows:
        return "check", "the control returned no rows, so check the control first"
    if len(rows) > MAX_ROWS:
        return "wrong", f"more than {MAX_ROWS} rows"
    if len(rows) != len(control_rows):
        return "wrong", "different number of rows"

    # Find which answer column holds each control column, whatever its name or position
    expected = Counter(control_rows)
    contents = [Counter(column) for column in zip(*rows)]
    choices = []
    for i, column in enumerate(zip(*control_rows)):
        wanted = Counter(column)
        same = [j for j, content in enumerate(contents) if content == wanted]
        if not same:
            return "wrong", f"no column matches the control's {control_names[i]}"
        choices.append(sorted(same, key=lambda j: j != i))  # try the same position first
    for match in islice(product(*choices), 5000):
        if len(set(match)) == len(match):
            matched = [tuple(row[j] for j in match) for row in rows]
            if Counter(matched) == expected:
                break
    else:
        return "wrong", "the values are right but combined into different rows"

    notes = []
    if question in ORDER_COLUMNS:
        keys = [c - 1 for c in ORDER_COLUMNS[question]]
        if max(keys) >= len(control_names):
            return "check", "ORDER_COLUMNS doesn't fit the control query"
        # Compare only the columns that decide the order, so ties can be in any order
        if [[r[k] for k in keys] for r in matched] != [[r[k] for k in keys] for r in control_rows]:
            return "wrong", "right rows, wrong order"
    if list(match) != sorted(match):
        notes.append("columns in a different order")
    if [names[j].lower() for j in match] != [n.lower() for n in control_names]:
        notes.append("column names differ: " + ", ".join(names[j] for j in match))
    extra = [name for j, name in enumerate(names) if j not in match]
    if extra:
        return "check", "; ".join(["right rows, but extra columns: " + ", ".join(extra)] + notes)
    return "correct", "; ".join(notes)


# ---------- 5. Go through the saved answers ----------

def run_clean(database, query):
    names, rows = database.run(query)
    return names, [tuple(clean(value) for value in row) for row in rows]


def judge(question, database, control, query):
    """Returns (verdict, number of rows, note) for one answer."""
    if not query:
        return "check", "", "the answer has no query in it"
    try:
        answer = run_clean(database, query)
    except NeedsPerson as reason:
        return reason.args[0], "", reason.args[1]
    except QueryTimeout:
        return "timeout", "", f"stopped after {TIMEOUT_SECONDS} seconds"
    except QueryError as error:
        message = " ".join(str(error).split())[:300]
        if not isinstance(database, MongoDB) and ";" in query.rstrip("; \n"):
            return "check", "", f"has several statements, so run it by hand ({message})"
        return "error", "", message
    verdict, note = compare(question, control, answer)
    return verdict, len(answer[1]), note


def find_control(question, database):
    folder = REPO / "control" / database
    for path in folder.glob("*.*"):
        if path.stem.upper() == question and path.suffix in (".sql", ".js"):
            return path.read_text(encoding="utf-8-sig").strip()
    return None


def load_results():
    if not OUTPUT.is_file():
        return {}
    with OUTPUT.open(newline="", encoding="utf-8-sig") as f:
        return {tuple(row[c] for c in COLUMNS[:5]): row for row in csv.DictReader(f)}


def save_results(results):
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    try:
        with OUTPUT.open("w", newline="", encoding="utf-8-sig") as f:
            writer = csv.DictWriter(f, COLUMNS)
            writer.writeheader()
            writer.writerows(results[key] for key in sorted(results))
    except PermissionError:
        sys.exit("Close results/metrics/accuracy.csv (is it open in Excel?) and try again.")


def main():
    parser = argparse.ArgumentParser(description="Check the saved answers.")
    parser.add_argument("--questions", help="for example E5 or P1,P2 (default: all)")
    parser.add_argument("--databases", help="mysql, postgresql, mongodb (default: all)")
    parser.add_argument("--models", help="for example claude,qwen (default: all)")
    parser.add_argument("--test", action="store_true", help="check results/test")
    args = parser.parse_args()
    load_dotenv(REPO / ".env", encoding="utf-8-sig")

    def wanted(value, choice):
        return not choice or value.lower() in [c.strip().lower() for c in choice.split(",")]

    folder = "test" if args.test else "raw"
    answers = []
    for path in sorted((REPO / "results" / folder).glob("*.txt")):
        match = FILE_NAME.fullmatch(path.name)
        if not match:
            print(f"Skipped {path.name}: not named like E1_mysql_gpt6_run1.txt")
            continue
        question, database, model, run = match.groups()
        if (wanted(question, args.questions) and wanted(database, args.databases)
                and wanted(model, args.models)):
            answers.append((database, question, model, run, path))
    if not answers:
        sys.exit(f"No matching answers in results/{folder}/")
    answers.sort()

    results = load_results()
    save_results(results)  # find out now if Excel has the file open
    totals, databases, controls = Counter(), {}, {}
    for database, question, model, run, path in answers:
        print(f"{path.stem} ... ", end="", flush=True)
        if (question, database) not in controls:
            query = find_control(question, database)
            if query is not None:
                try:
                    if database not in databases:
                        databases[database] = {"mysql": MySQL, "postgresql": PostgreSQL,
                                               "mongodb": MongoDB}[database]()
                    query = run_clean(databases[database], query)
                except KeyError as error:
                    sys.exit(f"\n{error} is missing from .env")
                except (pymysql.MySQLError, psycopg.Error) as error:
                    sys.exit(f"\nCan't log in to {database}. Are the databases started?\n{error}")
                except (QueryError, QueryTimeout, NeedsPerson) as error:
                    sys.exit(f"\nThe control query itself failed, fix it first: "
                             f"control/{database}/{question}\n{error!r}")
            controls[question, database] = query
        control = controls[question, database]
        if control is None:
            print("skipped, no control query yet")
            totals["skipped"] += 1
            continue

        query, notes = extract_query(path.read_text(encoding="utf-8"))
        verdict, count, note = judge(question, databases[database], control, query)
        key = (folder, question, database, model, run)
        old = results.get(key, {})
        results[key] = dict(zip(COLUMNS, key)) | {
            "verdict": verdict, "answer_rows": count, "control_rows": len(control[1]),
            "note": "; ".join([n for n in [note, *notes] if n]),
            "your_decision": old.get("your_decision", "")}
        save_results(results)
        totals[verdict] += 1
        print(verdict + (f" ({note})" if note else ""))

    print("\n" + ", ".join(f"{n} {verdict}" for verdict, n in totals.most_common()))
    print("Details: results/metrics/accuracy.csv")


if __name__ == "__main__":
    main()
