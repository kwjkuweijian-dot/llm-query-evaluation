"""Time every correct answer against the control query and, for E1 to E6, the slow query.

Do all the final timings on ONE laptop, plugged in, with other programs closed.
Run from the repo folder, after check_answers.py, with the databases started:
  python src/time_queries.py --dry-run
  python src/time_queries.py
  python src/time_queries.py --questions E5 --databases mysql

Only answers marked correct in results/metrics/accuracy.csv are timed. If you filled in
your_decision there, it replaces the script's verdict.
--dry-run lists what would be timed. --test uses the answers in results/test.
Results go to results/metrics/timings.csv after each question, so you can stop with
Ctrl+C and run the same command again to continue.

A time runs from sending the query until all its rows have arrived.
Run this test last; After running check_answers.py.
"""
import argparse
import csv
import re
import sys
import time
from collections import defaultdict
from statistics import median

import psycopg
import pymysql
from dotenv import load_dotenv

from check_answers import (OUTPUT as ACCURACY, READ_ONLY_USER, REPO, TIMEOUT_SECONDS,
                           MongoDB, MySQL, NeedsPerson, PostgreSQL, QueryError, QueryTimeout,
                           extract_query, find_control)

# ---------- 1. Settings ----------

TIMES = 5  # how often each query is timed
OUTPUT = REPO / "results" / "metrics" / "timings.csv"
KEY = ["folder", "question", "database", "query", "run"]
COLUMNS = KEY + ["median_seconds", "times_faster_than_slow", "times_faster_than_control",
                 "note"] + [f"time_{n}" for n in range(1, TIMES + 1)]


# ---------- 2. Time one query on each database ----------

def time_mysql(database, query):
    con = database.connect(READ_ONLY_USER, database.password)
    try:
        cur = con.cursor()
        cur.execute(f"SET SESSION max_execution_time = {TIMEOUT_SECONDS * 1000}")
        start = time.perf_counter()
        cur.execute(query)
        cur.fetchall()
        return time.perf_counter() - start
    except pymysql.MySQLError as error:
        if error.args and error.args[0] in (3024, 2013):
            raise QueryTimeout from None
        raise QueryError(str(error)) from None
    finally:
        con._force_close()


def time_postgresql(database, query):
    con = database.connect(READ_ONLY_USER, database.password)
    try:
        con.execute(f"SET statement_timeout = {TIMEOUT_SECONDS * 1000}")
        start = time.perf_counter()
        con.execute(query)  # returns once all the rows have arrived
        return time.perf_counter() - start
    except psycopg.errors.QueryCanceled:
        raise QueryTimeout from None
    except psycopg.Error as error:
        raise QueryError(str(error)) from None
    finally:
        con.close()


def time_mongodb(database, query):
    starts = [m.start() for m in re.finditer(r"^db\.", query, flags=re.M)]
    if MongoDB.UNSAFE.search(query) or not starts:
        raise QueryError("can't be run by the script")
    # The clock runs inside mongosh, so starting mongosh isn't counted
    done = database.mongosh(
        "const start__ = performance.now();\n"
        + query[:starts[-1]] + "const result__ = " + query[starts[-1]:] + "\n;"
        "if (result__ && result__.toArray) result__.toArray();\n"
        "print('SECONDS' + (performance.now() - start__) / 1000)")
    if done.returncode == 124:
        raise QueryTimeout
    found = re.search(r"^SECONDS([\d.e-]+)", done.stdout, flags=re.M)
    if done.returncode != 0 or not found:
        raise QueryError((done.stderr.strip() or done.stdout.strip())[:300])
    return float(found.group(1))


RUNNERS = {"mysql": (MySQL, time_mysql), "postgresql": (PostgreSQL, time_postgresql),
           "mongodb": (MongoDB, time_mongodb)}


# ---------- 3. Decide what to time ----------

def correct_answers(folder):
    """Returns {(question, database): [(model, run), ...]}"""
    if not ACCURACY.is_file():
        sys.exit("results/metrics/accuracy.csv is missing. Run check_answers.py first.")
    found, undecided = defaultdict(list), []
    with ACCURACY.open(newline="", encoding="utf-8-sig") as f:
        for row in csv.DictReader(f):
            if row["folder"] != folder:
                continue
            decision = (row["your_decision"] or "").strip().lower() or row["verdict"]
            if decision == "correct":
                found[row["question"], row["database"]].append((row["model"], row["run"]))
            elif decision not in ("wrong", "error", "timeout"):
                undecided.append(f"{row['question']}_{row['database']}_{row['model']} ({decision})")
    if undecided:
        print("Not timed, because nobody has decided yet. Write correct or wrong in the "
              "your_decision column:\n  " + "\n  ".join(undecided))
    return found


def queries_for(question, database, folder, answers):
    """Returns [(name, run, query), ...]: slow, control, then each model."""
    queries = []
    if question.startswith("E"):
        file_type = ".js" if database == "mongodb" else ".sql"
        slow = REPO / "prompts" / "enhancement" / f"{question}{file_type}"
        if not slow.is_file():
            sys.exit(f"Missing file: {slow.relative_to(REPO)}")
        queries.append(("slow", "", slow.read_text(encoding="utf-8-sig").strip()))
    queries.append(("control", "", find_control(question, database)))
    for model, run in sorted(answers):
        path = REPO / "results" / folder / f"{question}_{database}_{model}_run{run}.txt"
        if not path.is_file():
            sys.exit(f"Missing file: {path.relative_to(REPO)}. Pull the latest results first.")
        queries.append((model, run, extract_query(path.read_text(encoding="utf-8"))[0]))
    return queries


# ---------- 4. Time one question on one database ----------

def time_group(database_name, database, queries):
    """Returns {(name, run): (list of seconds, note)}"""
    timer = RUNNERS[database_name][1]
    timer(database, dict((name, query) for name, _, query in queries)["control"])  # warm-up
    times = {(name, run): [] for name, run, _ in queries}
    notes = {}
    # Go round all the queries five times, instead of one query five times in a row, so a
    # busy moment on the laptop doesn't hit only one of them.
    for number in range(1, TIMES + 1):
        print(f"  round {number}/{TIMES}", flush=True)
        for name, run, query in queries:
            if (name, run) in notes:
                continue
            try:
                times[name, run].append(timer(database, query))
            except QueryTimeout:
                notes[name, run] = f"timeout after {TIMEOUT_SECONDS} seconds"
            except QueryError as error:
                notes[name, run] = "could not be timed: " + " ".join(str(error).split())[:200]
    return {key: ([] if key in notes else times[key], notes.get(key, "")) for key in times}


# ---------- 5. Save, and go through everything ----------

def load_results():
    if not OUTPUT.is_file():
        return {}
    with OUTPUT.open(newline="", encoding="utf-8-sig") as f:
        return {tuple(row[c] for c in KEY): row for row in csv.DictReader(f)}


def save_results(results):
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    while True:
        try:
            with OUTPUT.open("w", newline="", encoding="utf-8-sig") as f:
                writer = csv.DictWriter(f, COLUMNS)
                writer.writeheader()
                writer.writerows(results[key] for key in sorted(results))
            return
        except PermissionError:  # don't lose timings because Excel has the file open
            input("Close results/metrics/timings.csv in Excel, then press Enter: ")


def ratio(other, own):
    return f"{other / own:.2f}" if other and own else ""


def main():
    parser = argparse.ArgumentParser(description="Time the correct answers.")
    parser.add_argument("--questions", help="for example E5 or P1,P2 (default: all)")
    parser.add_argument("--databases", help="mysql, postgresql, mongodb (default: all)")
    parser.add_argument("--test", action="store_true", help="use results/test")
    parser.add_argument("--again", action="store_true", help="also repeat finished timings")
    parser.add_argument("--dry-run", action="store_true", help="only list what would be timed")
    args = parser.parse_args()
    load_dotenv(REPO / ".env", encoding="utf-8-sig")

    def wanted(value, choice):
        return not choice or value.lower() in [c.strip().lower() for c in choice.split(",")]

    folder = "test" if args.test else "raw"
    answers = correct_answers(folder)
    results = load_results()
    todo = []
    for database in RUNNERS:
        for question in [f"{kind}{n}" for kind in "PE" for n in range(1, 7)]:
            if not wanted(question, args.questions) or not wanted(database, args.databases):
                continue
            if find_control(question, database) is None:
                print(f"Skipped {question} on {database}: no control query yet")
                continue
            queries = queries_for(question, database, folder, answers[question, database])
            keys = {(folder, question, database, name, run) for name, run, _ in queries}
            # Time the whole question again if an answer was added, to keep it comparable
            if args.again or not keys <= results.keys():
                todo.append((database, question, queries))

    print(f"\n{len(todo)} question and database pairs to time, "
          f"{sum(len(q) for _, _, q in todo)} queries, {TIMES} times each")
    if args.dry_run:
        for database, question, queries in todo:
            print(f"  {question} {database}: " + ", ".join(name for name, _, _ in queries))
        return

    save_results(results)  # find out now if Excel has the file open
    databases = {}
    began = time.perf_counter()
    for number, (database, question, queries) in enumerate(todo, 1):
        minutes = (time.perf_counter() - began) / 60
        print(f"[{number}/{len(todo)}] {question} {database} ({minutes:.0f} min so far)", flush=True)
        try:
            if database not in databases:
                databases[database] = RUNNERS[database][0]()
            timed = time_group(database, databases[database], queries)
        except KeyError as error:
            sys.exit(f"{error} is missing from .env")
        except (pymysql.MySQLError, psycopg.Error) as error:
            sys.exit(f"Can't log in to {database}. Are the databases started?\n{error}")
        except (QueryError, QueryTimeout) as error:
            sys.exit(f"The control query failed: control/{database}/{question}\n{error!r}")

        medians = {key: median(times) if times else None for key, (times, _) in timed.items()}
        # Remove old rows, such as an answer that has since been marked wrong
        results = {k: v for k, v in results.items() if k[:3] != (folder, question, database)}
        for (name, run), (times, note) in timed.items():
            own = medians[name, run]
            key = (folder, question, database, name, run)
            results[key] = dict.fromkeys(COLUMNS, "") | dict(zip(KEY, key)) | {
                "median_seconds": f"{own:.4f}" if own else "",
                "times_faster_than_slow": ratio(medians.get(("slow", "")), own),
                "times_faster_than_control": ratio(medians["control", ""], own),
                "note": note} | {f"time_{n}": f"{t:.4f}" for n, t in enumerate(times, 1)}
            print(f"    {name:<8} " + (f"{own:.4f} s" if own else note))
        save_results(results)

    print(f"\nDone. Details: {OUTPUT.relative_to(REPO).as_posix()}")


if __name__ == "__main__":
    main()
