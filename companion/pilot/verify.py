"""Run Chapter 7 SQL in a session-local fixture and produce book tables."""
import argparse
import csv
import hashlib
import io
import json
from pathlib import Path
import subprocess

BASE = Path(__file__).resolve().parent
REPORT = BASE.parents[1] / "reports"
FIXTURE = BASE / "fixture.sql"
QUERY_DIR = BASE / "queries"
RESULT_DIR = BASE / "results"


def execute(container, sql):
    result = subprocess.run(
        ["docker", "exec", "-i", container, "psql", "-XqAt",
         "-U", "postgres", "-v", "ON_ERROR_STOP=1", "-d", "postgres"],
        input=sql, encoding="utf-8", capture_output=True, check=False,
    )
    if result.returncode:
        raise RuntimeError(result.stderr.strip())
    return result.stdout.replace("\r\n", "\n")


def rows(raw):
    return list(csv.DictReader(io.StringIO(raw)))


def require(condition, message):
    if not condition:
        raise ValueError(message)


def verify(data):
    orders = rows(data["00_fixture"])
    grouped = rows(data["01_group"])
    totals = {row["customer_id"]: row["customer_total"] for row in grouped}
    require(totals == {"10": "180.00", "20": "90.00", "30": "25.00"}, "Customer totals")
    window = rows(data["02_window"])
    require(len(orders) == len(window) == 9, "Window preserves fixture grain")
    require(all(totals[row["customer_id"]] == row["customer_total"] for row in window),
            "Window totals reconcile with grouping")
    ranks = rows(data["03_ranks"])
    require([(r["slot"], r["amount_rank"], r["amount_band"]) for r in ranks[:3]]
            == [("1", "1", "1"), ("2", "1", "1"), ("3", "3", "2")], "Ranking peers")
    neighbors = rows(data["04_neighbors"])
    require(neighbors[2]["days_since"] == "0" and neighbors[-1]["next_id"] == "NULL"
            and neighbors[5]["prev_day"] == "NULL", "Offset and partition boundary")
    running = rows(data["05_running"])
    require([(r["through_day"], r["through_order"]) for r in running]
            == [("40.00", "40.00"), ("160.00", "100.00"), ("160.00", "160.00"),
                ("180.00", "180.00"), ("180.00", "180.00")], "Running frame semantics")
    moving = rows(data["06_moving"])
    require([(r["frame_rows"], r["known_amounts"], r["moving_avg"]) for r in moving]
            == [("1", "1", "40.00"), ("2", "2", "50.00"), ("3", "3", "53.33"),
                ("3", "3", "46.67"), ("3", "2", "40.00")], "Moving frame and NULL")
    values = rows(data["07_values"])
    require(values[0]["last_so_far"] == "101" and values[0]["last_id"] == "105"
            and values[-1]["first_id"] == "301", "Frame-sensitive values")
    top = rows(data["08_top"])
    require([r["order_id"] for r in top] == ["102", "103", "201", "202", "301"], "Top-N")
    date_range = rows(data["09_date_range"])
    require([(r["orders_in_3_dates"], r["orders_in_2_observed_dates"]) for r in date_range]
            == [("1", "1"), ("3", "3"), ("3", "3"), ("1", "3"), ("1", "2")],
            "Date range versus peer groups")
    cutoff = rows(data["10_cutoff"])
    require([r["order_id"] for r in cutoff] == ["102", "103", "101", "201", "202", "203", "301"],
            "Tie-inclusive ordinal cutoff")
    boundary = rows(data["11_boundary"])
    require(boundary[0]["previous_amount"] == "0" and boundary[1]["previous_amount"] == "NULL",
            "Missing previous row differs from previous row containing NULL")
    require(rows(data["12_count"])[0] == {"row_count": "5", "priced_count": "4"}, "NULL count")

    opening = rows(data["13_opening_history"])
    require([(r["order_id"], r["through_day"]) for r in opening]
            == [("102", "160.00"), ("103", "160.00")], "Opening history before display filter")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--container", default="apf-pilot-pg17")
    parser.add_argument("--check", action="store_true", help="Compare results instead of writing")
    options = parser.parse_args()
    setup = "SET TIME ZONE 'UTC'; SET DateStyle TO ISO, YMD;\n" + FIXTURE.read_text(encoding="utf-8")
    queries = sorted(QUERY_DIR.glob("*.sql"))
    data = {}
    for path in queries:
        query = path.read_text(encoding="utf-8").strip().removesuffix(";")
        statement = f"COPY ({query}) TO STDOUT WITH (FORMAT csv, HEADER true, NULL 'NULL');"
        data[path.stem] = execute(options.container, setup + "\n" + statement)
        require(data[path.stem] == execute(options.container, setup + "\n" + statement),
                f"Repeatability for {path.name}")
    verify(data)
    engine = execute(options.container, "SELECT version();").strip()
    metadata = {
        "status": "VERIFIED",
        "server": engine,
        "fixture_rows": 9,
        "query_count": len(data),
        "executions_per_query": 2,
        "fixture_sha256": hashlib.sha256(FIXTURE.read_bytes()).hexdigest(),
        "queries": {
            path.stem: {
                "sql_sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
                "result_sha256": hashlib.sha256(data[path.stem].encode()).hexdigest(),
            }
            for path in queries
        },
        "timing": "No performance measurements were taken.",
    }
    if options.check:
        for name, raw in data.items():
            require((RESULT_DIR / f"{name}.csv").read_text(encoding="utf-8") == raw,
                    f"Result drift for {name}")
        saved = json.loads((REPORT / "pilot-sql.json").read_text(encoding="utf-8"))
        require(saved["fixture_sha256"] == metadata["fixture_sha256"]
                and saved["queries"] == metadata["queries"], "SQL verification evidence drift")
    else:
        RESULT_DIR.mkdir(exist_ok=True)
        REPORT.mkdir(exist_ok=True)
        for name, raw in data.items():
            (RESULT_DIR / f"{name}.csv").write_text(raw, encoding="utf-8", newline="\n")
        (REPORT / "pilot-sql.json").write_text(json.dumps(metadata, indent=2) + "\n",
                                               encoding="utf-8")
    print(f"Verified {len(data)} SQL queries twice with boundary assertions on {engine}")


if __name__ == "__main__":
    main()
