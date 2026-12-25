"""Send the prompts to the four models through OpenRouter and save every answer.

Run from the repo folder:
  python src/call_models.py --test --questions E5 --databases mysql --dry-run
  python src/call_models.py --test --questions E5 --databases mysql
  python src/call_models.py

--test saves to results/test instead of results/raw.
--dry-run shows what would be sent, without calling any model.
Answers that are already saved are skipped, so it is safe to run again.
"""
import argparse
import csv
import os
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

import requests
from dotenv import load_dotenv

MODELS = {  # short name used in file names -> exact OpenRouter model
    "claude": "anthropic/claude-opus-5.6",
    "gpt6": "openai/gpt-6.3-astra",
    "gemini": "google/gemini-4-hydrogen",
    "qwen": "qwen/qwen-2.5-coder-32b-instruct",
}
NO_REASONING = {"qwen"}     # this model has no "thinking" setting
REASONING_EFFORT = "medium"  # the same for every model that can think
MAX_TOKENS = 16000          # longest answer allowed, including thinking
BUDGET_USD = 9.00           # stop once api_calls.csv adds up to this much

DATABASES = {  # short name -> name in the prompt, schema file, slow query file type
    "mysql": ("MySQL 8.4", "schema/mysql/schema.sql", ".sql"),
    "postgresql": ("PostgreSQL 17", "schema/postgresql/schema.sql", ".sql"),
    "mongodb": ("MongoDB 8.0 (mongosh)", "schema/mongodb/schema.js", ".js"),
}
QUESTIONS = ["P1", "P2", "P3", "P4", "P5", "P6", "E1", "E2", "E3", "E4", "E5", "E6"]

URL = os.environ.get("OPENROUTER_URL", "https://openrouter.ai/api/v1/chat/completions")
REPO = Path(__file__).resolve().parent.parent
LOG = REPO / "results" / "metrics" / "api_calls.csv"
COLUMNS = ["time_utc", "folder", "question", "database", "model", "run", "model_used",
           "provider", "input_tokens", "output_tokens", "reasoning_tokens", "cost_usd",
           "seconds", "finish_reason", "generation_id"]

#  Read and build prompts for the models

def read(path):
    if not path.is_file():
        sys.exit(f"Missing file: {path.relative_to(REPO)}")
    return path.read_text(encoding="utf-8-sig").strip()


def build_prompt(question, database):
    label, schema_file, file_type = DATABASES[database]
    if question.startswith("P"):
        template = "template_generation.txt"
        prompt_file = f"generation/{question.lower()}.txt"
    else:
        template = "template_enhancement.txt"
        prompt_file = f"enhancement/{question}{file_type}"
    return read(REPO / "prompts" / template).format(
        database=label,
        schema=read(REPO / schema_file),
        prompt=read(REPO / "prompts" / prompt_file),
    )


# Calls 1 model through OpenRouter and returns the JSON response. Raises RuntimeError on failure.

def ask(model, prompt, key):
    body = {
        "model": MODELS[model],
        "messages": [{"role": "user", "content": prompt}],
        "max_tokens": MAX_TOKENS,
    }
    if model not in NO_REASONING:
        body["reasoning"] = {"effort": REASONING_EFFORT}
    response = requests.post(
        URL, json=body, headers={"Authorization": f"Bearer {key}"}, timeout=900)
    if response.status_code in (401, 402, 403):
        sys.exit(f"OpenRouter refused the request ({response.status_code}). "
                 f"Check the key and your credit.\n{response.text[:500]}")
    if response.status_code != 200:
        raise RuntimeError(f"error {response.status_code}: {response.text[:300]}")
    data = response.json()
    if "choices" not in data:  # OpenRouter can report an error with status 200
        raise RuntimeError(f"no answer: {str(data)[:300]}")
    return data


# Save Output and cost. Log cost to prevent overspending. Return the total spent so far.

def money_spent():
    if not LOG.is_file():
        return 0.0
    with LOG.open(newline="", encoding="utf-8") as f:
        return sum(float(row["cost_usd"] or 0) for row in csv.DictReader(f))


def open_log():
    LOG.parent.mkdir(parents=True, exist_ok=True)
    try:
        f = LOG.open("a", newline="", encoding="utf-8")
    except PermissionError:
        sys.exit("Close results/metrics/api_calls.csv (is it open in Excel?) and try again.")
    writer = csv.DictWriter(f, COLUMNS)
    if LOG.stat().st_size == 0:
        writer.writeheader()
        f.flush()
    return f, writer


# Go through every question, database, model

def pick(text, allowed, what):
    """Turn "E5,E1" into a list, or use everything when nothing was given."""
    if not text:
        return list(allowed)
    by_lower = {name.lower(): name for name in allowed}
    names = [name.strip().lower() for name in text.split(",")]
    for name in names:
        if name not in by_lower:
            sys.exit(f"Unknown {what}: {name}. Choose from {', '.join(allowed)}")
    return [by_lower[name] for name in names]


def main():
    parser = argparse.ArgumentParser(description="Collect answers from the models.")
    parser.add_argument("--questions", help="for example E5 or P1,P2 (default: all)")
    parser.add_argument("--databases", help="mysql, postgresql, mongodb (default: all)")
    parser.add_argument("--models", help="claude, gpt6, gemini, qwen (default: all)")
    parser.add_argument("--run", type=int, default=1, help="run number (default: 1)")
    parser.add_argument("--test", action="store_true", help="save to results/test")
    parser.add_argument("--dry-run", action="store_true", help="call nothing, spend nothing")
    args = parser.parse_args()

    folder = "test" if args.test else "raw"
    out = REPO / "results" / folder
    todo = []
    for question in pick(args.questions, QUESTIONS, "question"):
        for database in pick(args.databases, DATABASES, "database"):
            prompt = build_prompt(question, database)
            for model in pick(args.models, MODELS, "model"):
                path = out / f"{question}_{database}_{model}_run{args.run}.txt"
                if not path.exists():
                    todo.append((question, database, model, prompt, path))

    print(f"{len(todo)} calls to make. Answers go to results/{folder}/")
    if not todo:
        return
    if args.dry_run:
        for _, _, _, _, path in todo:
            print("  ", path.name)
        print("\n----- first prompt -----\n" + todo[0][3])
        return

    load_dotenv(REPO / ".env", encoding="utf-8-sig")
    key = os.environ.get("OPENROUTER_API_KEY", "").strip()
    if not key:
        sys.exit("OPENROUTER_API_KEY is missing from .env")
    if input("This spends OpenRouter credit. Type yes to start: ").strip().lower() != "yes":
        return

    out.mkdir(parents=True, exist_ok=True)
    spent = money_spent()
    failed = 0
    log_file, log = open_log()
    with log_file:
        for number, (question, database, model, prompt, path) in enumerate(todo, 1):
            if spent >= BUDGET_USD:
                sys.exit(f"Stopped: ${spent:.2f} spent, the limit is ${BUDGET_USD:.2f}.")
            print(f"[{number}/{len(todo)}] {path.stem} ... ", end="", flush=True)
            started = time.perf_counter()
            try:
                data = ask(model, prompt, key)
            except (requests.RequestException, RuntimeError) as error:
                failed += 1
                print(f"FAILED, {error}")
                continue
            seconds = time.perf_counter() - started

            choice = data["choices"][0]
            answer = choice["message"].get("content") or ""
            if answer:
                with path.open("w", encoding="utf-8", newline="") as f:
                    f.write(answer)

            usage = data.get("usage") or {}
            cost = usage.get("cost") or 0
            details = usage.get("completion_tokens_details") or {}
            finish = choice.get("finish_reason")
            spent += cost
            log.writerow({
                "time_utc": datetime.now(timezone.utc).isoformat(timespec="seconds"),
                "folder": folder, "question": question, "database": database,
                "model": model, "run": args.run, "model_used": data.get("model"),
                "provider": data.get("provider"),
                "input_tokens": usage.get("prompt_tokens"),
                "output_tokens": usage.get("completion_tokens"),
                "reasoning_tokens": details.get("reasoning_tokens"),
                "cost_usd": cost, "seconds": round(seconds, 1),
                "finish_reason": finish, "generation_id": data.get("id"),
            })
            log_file.flush()

            print(f"${cost:.4f}, {seconds:.0f}s")
            if not answer:
                failed += 1
                print(f"    WARNING: empty answer, nothing saved (finish reason: {finish})")
            elif finish != "stop":
                print(f"    WARNING: the answer may be cut off (finish reason: {finish})")

    print(f"\nDone. Total spent so far: ${spent:.2f}")
    if failed:
        print(f"{failed} calls gave no answer. Run the same command again to retry only those.")


if __name__ == "__main__":
    main()
