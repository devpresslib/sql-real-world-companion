# SQL for Real-World Data Engineering companion lab

The shared lab models Northstar Shop, a fictional e-commerce business. It uses PostgreSQL 17.12 and Python 3.13.x. Python code uses the standard library. Compose pins the official `postgres:17.12-bookworm` image. [PostgreSQL 17 documentation](https://www.postgresql.org/docs/17/), [Python 3.13 documentation](https://docs.python.org/3.13/), [PostgreSQL Docker Official Image](https://hub.docker.com/_/postgres).

## Start and run

From the repository root, start the Linux container in Docker Desktop or another Docker Engine with Compose:

```shell
docker compose -f companion/docker-compose.yml up -d --wait
python companion/python/lab.py load
python companion/python/lab.py run sql/chapters/03.sql
python companion/python/lab.py test
python -m unittest discover -s companion/tests -v
```

Connect with `psql -h 127.0.0.1 -p 55432 -U lab -d lab` using the local-only password `local-lab-only`. Set the `LAB_PORT` environment variable before startup to change the host port. Use `docker compose -f companion/docker-compose.yml stop` to stop the service while retaining its data.

**Load and test replace all 16 shared tables' rows**, including warehouse tables and run logs, in the selected database. Use a dedicated lab database. The pilot uses its own fixture and scripts under `pilot/`; its schema and tables should be separate from the shared `public` tables.

## Host PostgreSQL fallback

With locally installed PostgreSQL 17 and `psql` on PATH, create a dedicated `lab` database and a login role that owns it. Set the libpq environment variables `PGHOST`, `PGPORT`, `PGUSER`, and `PGDATABASE` for that database. Use a PostgreSQL password file or an interactive password prompt. Defaults are `127.0.0.1`, `5432`, `lab`, and `lab`, respectively. The same runner initializes the schema and loads the same fixtures:

```shell
python companion/python/lab.py --host load
python companion/python/lab.py --host run sql/chapters/03.sql
python companion/python/lab.py --host test
```

## Interface for chapter and project authors

- `sql/00_schema.sql` defines the shared schema. Use `sql/chapters/01.sql` through `sql/chapters/16.sql` as runnable entry points. Run a script with the runner to enforce UTC, the `public` search path, and immediate failure on SQL errors.
- Use the default `small` profile and seed 42 for reproducible book results. It has 24 customers, 12 products, 120 orders, 240 order lines, and 240 events. Reinitialize before capturing results affected by writes. Each row of `order_items` identifies one order line by `(order_id, line_no)`. Money uses integer cents, and timestamps use `timestamptz`. Chapter 8 explicitly groups by New York calendar date.
- Use `python companion/python/lab.py load --profile large` for planner experiments, then run Chapters 13 and 14. The large profile has 250,000 orders and 500,000 order lines. Plans and runtime measurements depend on data size, statistics, and environment.
- Clean tables include absent customer emails, anonymous events, canceled orders, refunded payments, unshipped orders, and intentionally skewed product demand. `staging_orders` contains six isolated source records with duplicates, a late arrival, an invalid status, an unknown customer, and missing fields. Source timestamps use two offsets. PostgreSQL stores the instants and the runner displays them in UTC.
- Run the four scripts in `projects/` with the same `run` command. They report order operations, rank weekly merchandise, classify ingestion records, and build an analytics warehouse. The capstone refreshes completed order-line gross sales in one transaction and records each successful refresh. Refunded payments are separate from gross sales.
- `test` loads a fresh fixture, executes all 16 chapter entry points and all four projects, then checks fixture counts, data-quality cases, and reconciliation after two capstone runs. Add `--profile large` to validate the performance fixture.

## Check the book's captured examples

From the companion repository root, run the script below to reproduce all four projects in a separate disposable container with PostgreSQL 17.12 and the small fixture. It checks the reporting dates, order and line counts, cents, receipt lineage, replay, two concurrent refreshes, and forced rollback. It leaves the shared Compose database alone.

```shell
python companion/python/verify_projects.py
```

Verify standalone query CSVs on the existing small Compose fixture by supplying their SQL paths explicitly. The verifier runs read-only queries twice in UTC and compares the result with its corresponding CSV. The query plan and isolation experiments have separate verifiers in `sql/chapters/13/` and `sql/chapters/15/`. Chapter 7's session-local fixture is documented in `pilot/README.md`.

```shell
python companion/python/capture_examples.py --check companion/sql/chapters/02/01_connection.sql companion/sql/chapters/02/02_fixture.sql
```
