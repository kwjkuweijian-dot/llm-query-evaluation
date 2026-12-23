# LLMs for SQL and NoSQL query generation and enhancement

SEG2102 group project. We compare four LLMs with human-written queries on two tasks: writing a query from a plain-English prompt, and rewriting a slow query to run faster. Every task runs on MySQL, PostgreSQL and MongoDB.

**Models:** Gemini Neon, GPT 6, Claude Opus 5.6, Qwen2.5-Coder-32B
**Control:** human-written queries

## Team

| Name | Student ID | Responsible for |
| --- | --- | --- |
| TODO | TODO | TODO |
| TODO | TODO | TODO |
| TODO | TODO | TODO |

## Set up

You need Git and Docker Desktop. Run every command from the repo folder.

1. Clone the repo and open its folder.
2. Copy `.env.example` to `.env`. Fill in the two database passwords, using letters and numbers only. Add API keys only if you will call the LLMs.
3. Start the databases:

   ```
   docker compose up -d --wait
   ```

4. Create the tables. **Each script deletes that database's existing data first.**

   ```
   docker compose exec mysql sh -c 'mysql -uroot -p$MYSQL_ROOT_PASSWORD < schema/mysql/schema.sql'
   docker compose exec postgres psql -U postgres -d academic_marks_db -v ON_ERROR_STOP=1 -f schema/postgresql/schema.sql
   docker compose exec mongodb mongosh --quiet academic_marks_db schema/mongodb/schema.js
   ```

5. Load the test data into MySQL:

   ```
   docker compose exec mysql sh -c 'mysql -uroot -p$MYSQL_ROOT_PASSWORD < data/seed_mysql.sql'
   ```

   TODO: add the PostgreSQL and MongoDB load commands once those scripts exist.

`docker compose down` stops the databases and keeps the data. `docker compose down -v` also deletes the data.

## Connect with a database app

| Database | Host | Port | User | Password |
| --- | --- | --- | --- | --- |
| MySQL | 127.0.0.1 | 3307 | root | `MYSQL_ROOT_PASSWORD` in `.env` |
| PostgreSQL | 127.0.0.1 | 5433 | postgres | `POSTGRES_PASSWORD` in `.env` |
| MongoDB | 127.0.0.1 | 27018 | none | none |

The database is called `academic_marks_db` in all three.

## Where things are

| Folder | What goes in it |
| --- | --- |
| `schema/` | One schema per database, plus tests for the marking rules |
| `data/` | Test data scripts |
| `prompts/generation/` | Prompts 1 to 6, one file each |
| `prompts/enhancement/` | Slow queries E1 to E6, one file each |
| `control/` | Human-written queries, one folder per database |
| `src/` | Code that calls the LLMs, runs the queries and checks the results |
| `results/raw/` | Every LLM answer exactly as it came back. Never edit these |
| `results/metrics/` | Accuracy, run time and token counts as CSV |
| `results/charts/` | Charts for the report |
| `docs/` | Flowchart and screenshots |

**Naming:** use the prompt ID everywhere, so `prompts/enhancement/E1.sql` matches `control/mysql/E1.sql` and `results/raw/E1_mysql_gpt6_run1.txt`.

## Rules for the team

- Never commit `.env`. If an API key is ever committed, revoke it straight away, because deleting the file does not remove it from the history.
- Do not change anything in `schema/` once LLM testing starts. Every model must see the same schema.
- Work on a branch and open a pull request. Pull before you start.
- Do all the final timed runs on one laptop.
