"""Capture observed PostgreSQL 17.12 plan shapes on an isolated large lab."""

import argparse
import csv
import io
import json
from pathlib import Path
import sys
from time import monotonic, sleep


CHAPTERS = Path(__file__).resolve().parents[1]
COMPANION = CHAPTERS.parents[1]
sys.path.insert(0, str(COMPANION / "python"))
from fixtures import emit
from verify_projects import IMAGE, docker, psql


def plans(container, chapter):
    script = (CHAPTERS / f"{chapter}.sql").read_text(encoding="utf-8")
    script = script.replace("EXPLAIN (", "EXPLAIN (FORMAT JSON, ")
    output = psql(container, data="SET max_parallel_workers_per_gather = 0;\n" + script).stdout.strip()
    decoder = json.JSONDecoder()
    while output:
        result, stop = decoder.raw_decode(output)
        yield result[0]["Plan"]
        output = output[stop:].strip()


def leaf_relations(plan):
    if "Relation Name" in plan:
        yield plan["Relation Name"]
    for child in plan.get("Plans", []):
        yield from leaf_relations(child)


def capture(container, write):
    deadline = monotonic() + 45
    while docker("exec", container, "pg_isready", "-h", "127.0.0.1", "-U", "lab", "-d", "lab",
                 check=False).returncode:
        if monotonic() >= deadline:
            raise RuntimeError("The isolated PostgreSQL container did not start")
        sleep(1)
    if psql(container, "-c", "SHOW server_version").stdout.strip().split()[0] != "17.12":
        raise RuntimeError("Expected PostgreSQL 17.12")
    psql(container, data=(COMPANION / "sql" / "00_schema.sql").read_text(encoding="utf-8"))
    fixture = io.StringIO()
    emit(fixture, "large", 42)
    psql(container, data=fixture.getvalue())
    scan_rows = [(variant, plan["Node Type"], plan["Plan Rows"], plan["Actual Rows"],
                  plan["Actual Loops"])
                 for variant, plan in zip(("Customer before", "Completed before", "Customer after",
                                           "Completed after"), plans(container, 13), strict=True)]
    if any(row[3:] != expected for row, expected in zip(scan_rows, ((25, 1), (225000, 1),
                                                                   (25, 1), (225000, 1)), strict=True)):
        raise RuntimeError(f"Unexpected order cardinality: {scan_rows}")
    pruning = [(variant, ", ".join(sorted(leaf_relations(plan))))
               for variant, plan in zip(("Direct range", "Month function"), plans(container, 14), strict=True)]
    if [row[1] for row in pruning] != ["partition_feb", "partition_feb, partition_jan"]:
        raise RuntimeError(f"Unexpected partition access: {pruning}")
    evidence = {
        "13/02_index_plans.csv": (("configuration", "top_node", "estimated_rows", "actual_rows", "loops"), scan_rows),
        "14/03_partition_plans.csv": (("predicate", "scanned_children"), pruning),
    }
    for relative, (header, rows) in evidence.items():
        output = io.StringIO()
        writer = csv.writer(output, lineterminator="\n")
        writer.writerow(header)
        writer.writerows(rows)
        if write:
            (CHAPTERS / relative).write_text(output.getvalue(), encoding="utf-8", newline="\n")
        print(output.getvalue(), end="")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--capture", action="store_true", help="Write the new server's plan evidence")
    options = parser.parse_args()
    container = docker("run", "--detach", "--rm", "--network", "none", "--env", "POSTGRES_USER=lab",
                       "--env", "POSTGRES_DB=lab", "--env", "POSTGRES_PASSWORD=local-lab-only",
                       IMAGE).stdout.strip()
    try:
        capture(container, options.capture)
    finally:
        docker("stop", container)


if __name__ == "__main__":
    main()
