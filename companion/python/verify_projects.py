"""Check the four book projects in an isolated PostgreSQL 17.12 container."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import csv
import io
from pathlib import Path
import subprocess
from time import monotonic, sleep

from fixtures import emit


ROOT = Path(__file__).resolve().parents[1]
PROJECTS = ROOT / "projects"
IMAGE = "postgres:17.12-bookworm"


def docker(*args, data=None, check=True):
    result = subprocess.run(["docker", *args], input=data, capture_output=True, encoding="utf-8")
    if check and result.returncode:
        raise RuntimeError(result.stderr.strip() or result.stdout.strip())
    return result


def psql(container, *args, data=None, check=True):
    return docker("exec", "-i", container, "psql", "-XqAt", "-U", "lab", "-d", "lab",
                  "-v", "ON_ERROR_STOP=1", *args, data=data, check=check)


def capture(container, relative, setup=""):
    statement = (PROJECTS / relative).read_text(encoding="utf-8").strip().removesuffix(";")
    return psql(container, data=("BEGIN; SET LOCAL TIME ZONE 'UTC'; SET LOCAL DateStyle TO ISO, YMD;\n"
                                f"{setup}\nCOPY ({statement}) TO STDOUT WITH (FORMAT csv, HEADER true);\n"
                                "ROLLBACK;")).stdout


def require(ok, message):
    if not ok:
        raise ValueError(message)


def rows(data):
    return list(csv.DictReader(io.StringIO(data)))


def wait_for_locks(container, granted, count):
    deadline = monotonic() + 10
    query = ("SELECT COUNT(*) FROM pg_locks WHERE locktype = 'advisory' "
             f"AND classid = 0 AND objid = 170313 AND objsubid = 1 AND granted IS {granted}")
    while monotonic() < deadline:
        if int(psql(container, "-c", query).stdout.strip()) >= count:
            return
        sleep(0.25)
    raise RuntimeError(f"Expected {count} advisory lock entries with granted={granted}")


def verify_reporting(container):
    names = ("01/01_completed_orders.sql", "01/02_weekly_sales.sql", "01/03_reconciliation.sql",
             "02/01_membership.sql", "02/02_retention.sql")
    outputs = {name: capture(container, name) for name in names}
    orders, weekly, audit, membership, retention = (rows(outputs[name]) for name in names)
    order_ids = {int(row["order_id"]) for row in orders}
    require(len(orders) == 108 and order_ids == {i for i in range(1, 121) if i % 10},
            "Unexpected completed order keys")
    require(len(weekly) == 3 and {row["week_start"] for row in weekly} == {"2024-01-01"},
            "Unexpected weekly grain")
    require(sum(int(row["line_count"]) for row in orders) ==
            sum(int(row["line_count"]) for row in weekly) == int(audit[0]["source_lines"]) == 216 and
            sum(int(row["gross_cents"]) for row in orders) ==
            sum(int(row["gross_cents"]) for row in weekly) == int(audit[0]["source_gross_cents"]) == 4737852 and
            audit[0]["orders_without_lines"] == "0", "Weekly reconciliation failed")
    require(len(membership) == 24 and {int(row["customer_id"]) for row in membership} == set(range(1, 25)) and
            all(row["cohort_month"] == "2024-01-01" for row in membership), "Unexpected cohort membership")
    require([(row["month_offset"], row["cohort_size"], row["active_customers"])
             for row in retention] == [("0", "24", "24"), ("1", "24", "0"), ("2", "24", "0")],
            "Unexpected observed cohort grid")

    sales_edge = rows(capture(container, names[0], """
        INSERT INTO orders (order_id, customer_id, ordered_at, status) VALUES
          (900, 1, '2024-01-01 00:00:00+00', 'complete'),
          (901, 1, '2024-01-08 00:00:00+00', 'complete'),
          (902, 1, '2024-01-07 23:59:59+00', 'cancelled');
    """))
    extra_sales = [row for row in sales_edge if int(row["order_id"]) >= 900]
    require(len(extra_sales) == 1 and extra_sales[0]["order_id"] == "900" and
            extra_sales[0]["line_count"] == "0" and not extra_sales[0]["gross_cents"],
            "Sales boundary or missing-line behavior failed")

    retention_edge = rows(capture(container, names[4], """
        INSERT INTO orders (order_id, customer_id, ordered_at, status) VALUES
          (900, 1, '2024-02-01 12:00:00+00', 'complete'),
          (901, 1, '2024-02-02 12:00:00+00', 'complete'),
          (902, 2, '2024-03-10 08:00:00+00', 'cancelled'),
          (903, 3, '2024-04-01 03:59:59+00', 'complete'),
          (904, 4, '2024-04-01 04:00:00+00', 'complete');
    """))
    require([(row["month_offset"], row["active_customers"]) for row in retention_edge] ==
            [("0", "24"), ("1", "1"), ("2", "1")], "Customer-month distinctness or New York cutoff failed")
    return outputs


def test(container):
    deadline = monotonic() + 45
    while docker("exec", container, "pg_isready", "-h", "127.0.0.1", "-U", "lab", "-d", "lab",
                 check=False).returncode:
        if monotonic() >= deadline:
            raise RuntimeError("The isolated PostgreSQL container did not become ready")
        sleep(1)
    psql(container, "-f", "/lab/sql/00_schema.sql")
    fixture = io.StringIO()
    emit(fixture, "small", 42)
    psql(container, data=fixture.getvalue())
    version = psql(container, "-c", "SHOW server_version").stdout.strip()
    require(version.split()[0] == "17.12", f"Unexpected server: {version}")
    reporting = verify_reporting(container)
    audit = capture(container, "03-ingestion-audit.sql")
    require([row["disposition"] for row in rows(audit)] == [
        "duplicate", "on time", "late", "invalid", "unknown customer", "invalid"
    ], "Staging dispositions differ from the controlled fixture cases")

    def refresh():
        psql(container, "-f", "/lab/projects/04/run.sql")

    refresh()
    balance = capture(container, "03/01_source_balance.sql")
    reconciliation = capture(container, "03/02_reconcile_warehouse.sql")
    totals = capture(container, "04/02_daily_totals.sql")
    source = rows(balance)[0]
    require(rows(reconciliation) == [{"source_rows": source["expected_fact_rows"],
                                      "fact_rows": source["expected_fact_rows"],
                                      "missing_or_wrong": "0", "extra_or_wrong": "0"}],
            "Warehouse differs from source lines")
    require(sum(int(row["gross_cents"]) for row in rows(totals)) == int(source["expected_gross_cents"]),
            "Warehouse gross does not reconcile")

    refresh()
    require(capture(container, "04/02_daily_totals.sql") == totals and
            capture(container, "03/02_reconcile_warehouse.sql") == reconciliation,
            "Replay changed the result")
    with ThreadPoolExecutor(max_workers=3) as pool:
        blocker = pool.submit(psql, container, "-c", "BEGIN; "
                              "SELECT pg_advisory_xact_lock(170313); "
                              "SELECT pg_sleep(30) /* project QA blocker */;", check=False)
        try:
            wait_for_locks(container, "TRUE", 1)
            concurrent = (pool.submit(refresh), pool.submit(refresh))
            wait_for_locks(container, "FALSE", 2)
        finally:
            psql(container, "-c", "SELECT pg_cancel_backend(pid) FROM pg_stat_activity "
                 "WHERE pid <> pg_backend_pid() AND query LIKE '%project QA blocker%' "
                 "AND wait_event = 'PgSleep';")
        require(blocker.result().returncode != 0, "The QA blocker was not canceled")
        for run in concurrent:
            run.result()
    require(capture(container, "03/02_reconcile_warehouse.sql") == reconciliation,
            "Concurrent refreshes changed the warehouse")
    log = capture(container, "04/01_run_log.sql")
    require(rows(log) == [{"run_id": str(run_id), "fact_rows": source["expected_fact_rows"]}
                          for run_id in range(1, 5)], "Expected one log record for each successful refresh")

    psql(container, data="""
        CREATE FUNCTION fail_fixture_insert() RETURNS trigger LANGUAGE plpgsql AS $$
        BEGIN RAISE EXCEPTION 'forced project test failure'; END; $$;
        CREATE TRIGGER fail_fixture_insert BEFORE INSERT ON fact_sales
        FOR EACH STATEMENT EXECUTE FUNCTION fail_fixture_insert();
    """)
    failed = psql(container, "-f", "/lab/projects/04/run.sql", check=False)
    require(failed.returncode and "forced project test failure" in failed.stderr,
            "The deliberate insert failure was not observed")
    require(capture(container, "04/02_daily_totals.sql") == totals and
            capture(container, "03/02_reconcile_warehouse.sql") == reconciliation and
            capture(container, "04/01_run_log.sql") == log,
            "A failed refresh changed published facts or success logs")
    lineage = capture(container, "04/03_raw_to_mart.sql")
    lineage_rows = rows(lineage)
    for row in lineage_rows:
        require(int(row.pop("ingest_id")) == int(row["order_id"]) * 10 + 2,
                "A superseded or invalid raw receipt entered the mart")
    fact_rows = rows(psql(container, data="""
        COPY (SELECT * FROM fact_sales ORDER BY order_id, line_no)
        TO STDOUT WITH (FORMAT csv, HEADER true);
    """).stdout)
    require(lineage_rows == fact_rows, "Raw receipt lineage does not reconcile with the curated mart")
    lineage_sample = "\n".join(lineage.splitlines()[:4]) + "\n"
    return {**reporting, "03-ingestion-audit.sql": audit, "03/01_source_balance.sql": balance,
            "03/02_reconcile_warehouse.sql": reconciliation, "04/01_run_log.sql": log,
            "04/02_daily_totals.sql": totals, "04/03_raw_to_mart.sql": lineage,
            "04/03_lineage_sample.csv": lineage_sample}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--capture", action="store_true", help="Write verified result CSVs")
    options = parser.parse_args()
    container = docker("run", "--detach", "--rm", "--network", "none",
                       "--env", "POSTGRES_USER=lab", "--env", "POSTGRES_DB=lab",
                       "--env", "POSTGRES_PASSWORD=local-lab-only",
                       "--mount", f"type=bind,source={ROOT},target=/lab,readonly", IMAGE).stdout.strip()
    try:
        outputs = test(container)
        for relative, result in outputs.items():
            path = (PROJECTS / relative).with_suffix(".csv")
            if options.capture:
                path.write_text(result, encoding="utf-8", newline="\n")
            else:
                require(path.read_text(encoding="utf-8") == result, f"Result drift: {path}")
    finally:
        docker("stop", container)
    print("Verified all four projects, including reporting boundaries, replay, contention, and rollback on PostgreSQL 17.12.")


if __name__ == "__main__":
    main()
