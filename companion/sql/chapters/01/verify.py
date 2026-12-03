"""Capture Chapter 1 results twice and verify against the shared small fixture."""

import argparse
import csv
import io
from pathlib import Path
import subprocess
import sys


HERE = Path(__file__).resolve().parent
COMPANION = HERE.parents[2]
sys.path.insert(0, str(COMPANION / "python"))
from fixtures import emit


def csv_rows(raw):
    return list(csv.reader(io.StringIO(raw)))


def expected_rows():
    fixture = io.StringIO()
    emit(fixture, "small", 42)
    tables = {}
    for chunk in fixture.getvalue().split("COPY public.")[1:]:
        header, body = chunk.split("\n", 1)
        tables[header.split()[0]] = csv_rows(body.split("\n\\.\n", 1)[0])

    line_rows = tables["order_items"]
    completed = {row[0] for row in tables["orders"] if row[1] == "1" and row[3] == "complete"}
    matched = [row for row in line_rows if row[0] in completed]
    gross = sum(int(row[3]) * int(row[4]) for row in matched)
    return {
        "01_grains": [["relation", "row_count"]] + [
            [name, str(len(tables[name]))] for name in ("customers", "order_items", "orders")
        ],
        "02_order_lines": [
            ["order_id", "line_no", "product_id", "quantity", "unit_price_cents", "gross_cents"]
        ] + [row + [str(int(row[3]) * int(row[4]))] for row in line_rows if row[0] == "1"],
        "03_customer_join_audit": [
            ["input", "line_rows", "gross_cents"],
            ["1. Baseline", str(len(matched)), str(gross)],
            ["2. Clean customer", str(len(matched)), str(gross)],
            ["3. Duplicate customer", str(len(matched) * 2), str(gross * 2)],
        ],
    }


def query(sql):
    command = ["docker", "compose", "exec", "-T", "db", "psql", "-XqAt",
               "-U", "lab", "-d", "lab", "-v", "ON_ERROR_STOP=1"]
    return subprocess.run(command, cwd=COMPANION, input=sql, encoding="utf-8",
                          stdout=subprocess.PIPE, check=True).stdout


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Verify saved CSVs without writing")
    options = parser.parse_args()
    version = query("SHOW server_version;").strip()
    if version.split()[0] != "17.12":
        raise ValueError(f"Expected PostgreSQL 17.12, found {version}")
    results = {}
    for name, expected in expected_rows().items():
        statement = (HERE / f"{name}.sql").read_text(encoding="utf-8").strip().removesuffix(";")
        sql = ("BEGIN READ ONLY; SET LOCAL TIME ZONE 'UTC'; SET LOCAL search_path TO public;\n"
               f"COPY ({statement}) TO STDOUT WITH (FORMAT csv, HEADER true);\nROLLBACK;")
        raw = query(sql)
        if csv_rows(raw) != expected or query(sql) != raw:
            raise ValueError(f"Result mismatch for {name}. Use the small lab fixture with seed 42.")
        results[name] = raw
    for name, raw in results.items():
        path = HERE / f"{name}.csv"
        if options.check:
            if path.read_text(encoding="utf-8") != raw:
                raise ValueError(f"Saved output differs for {name}")
        else:
            path.write_text(raw, encoding="utf-8", newline="\n")
    print(f"Verified {len(results)} Chapter 1 queries twice on PostgreSQL {version}.")


if __name__ == "__main__":
    main()
