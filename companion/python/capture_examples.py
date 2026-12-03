"""Capture a deterministic CSV from each named, read-only book query."""

import argparse
import csv
import io
from pathlib import Path
import subprocess


ROOT = Path(__file__).resolve().parents[1]


def query(sql):
    command = ["docker", "compose", "exec", "-T", "db", "psql", "-XqAt",
               "-U", "lab", "-d", "lab", "-v", "ON_ERROR_STOP=1"]
    result = subprocess.run(command, input=sql, encoding="utf-8", cwd=ROOT,
                            capture_output=True)
    if result.returncode:
        raise RuntimeError(result.stderr.strip())
    return result.stdout


def capture(path):
    statement = path.read_text(encoding="utf-8-sig").strip().removesuffix(";")
    sql = ("BEGIN READ ONLY; SET LOCAL TIME ZONE 'UTC'; SET LOCAL DateStyle TO ISO, YMD; "
           "SET LOCAL search_path TO public;\n"
           f"COPY ({statement}) TO STDOUT WITH (FORMAT csv, HEADER true, NULL 'NULL');\n"
           "ROLLBACK;")
    result = query(sql)
    if result != query(sql):
        raise ValueError(f"Query output differed between runs: {path}")
    rows = list(csv.reader(io.StringIO(result), strict=True))
    if not rows or not rows[0] or any(len(row) != len(rows[0]) for row in rows):
        raise ValueError(f"Expected a CSV with consistent columns: {path}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("sql", nargs="+", type=Path, help="Workspace paths to single-query SQL files")
    args = parser.parse_args()
    paths = [path.resolve() for path in args.sql]
    if any(not path.is_file() or path.suffix != ".sql" or not path.is_relative_to(ROOT) for path in paths):
        parser.error("each file must be an existing .sql file inside companion/")
    version = query("SHOW server_version;").strip()
    if version.split()[0] != "17.12":
        raise ValueError(f"Expected PostgreSQL 17.12, found {version}")
    shape = query("SELECT (SELECT count(*) FROM customers), (SELECT count(*) FROM orders), "
                  "(SELECT count(*) FROM order_items);").strip()
    if shape != "24|120|240":
        raise ValueError(f"Expected the small fixture shape (24|120|240), got {shape}")
    outputs = {path.with_suffix(".csv"): capture(path) for path in paths}
    for target, result in outputs.items():
        if args.check:
            if target.read_text(encoding="utf-8") != result:
                raise ValueError(f"Saved output differs: {target}")
        else:
            target.write_text(result, encoding="utf-8", newline="\n")
    print(f"Verified {len(outputs)} book queries twice on PostgreSQL {version}.")


if __name__ == "__main__":
    main()
