"""Capture an ordered two-session snapshot experiment on the Compose lab."""

import argparse
import csv
import io
from pathlib import Path
import subprocess
from uuid import uuid4


HERE = Path(__file__).resolve().parent
COMPANION = HERE.parents[2]
PSQL = ["docker", "compose", "exec", "-T", "db", "stdbuf", "-oL", "psql", "-XqAt",
        "-U", "lab", "-d", "lab", "-v", "ON_ERROR_STOP=1"]


def run(sql):
    result = subprocess.run(PSQL, cwd=COMPANION, input=sql, encoding="utf-8",
                            capture_output=True, timeout=20, check=False)
    if result.returncode:
        raise RuntimeError(result.stderr.strip())
    return result.stdout.strip()


def read_transaction(table, isolation):
    lookup = f"SELECT on_hand FROM {table} WHERE product_id = 1;"
    with subprocess.Popen(PSQL, cwd=COMPANION, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          encoding="utf-8") as reader:
        try:
            reader.stdin.write(f"SET statement_timeout = '5s'; BEGIN ISOLATION LEVEL {isolation};\n{lookup}\n")
            reader.stdin.flush()
            before = reader.stdout.readline().strip()
            if before != "1":
                raise RuntimeError(f"Expected the initial inventory balance of 1, got {before!r}")
            changed = run(f"UPDATE {table} SET on_hand = on_hand - 1 "
                          "WHERE product_id = 1 AND on_hand >= 1 RETURNING on_hand;")
            if changed != "0":
                raise RuntimeError(f"Expected the independent session to commit 0, got {changed!r}")
            reader.stdin.write(f"{lookup}\nCOMMIT;\n{lookup}\n\\q\n")
            reader.stdin.flush()
            after, fresh = (reader.stdout.readline().strip(), reader.stdout.readline().strip())
            if reader.wait(timeout=10):
                raise RuntimeError("The reading session failed")
        finally:
            if reader.poll() is None:
                reader.kill()
    return before, changed, after, fresh


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--capture", action="store_true", help="Write the verified CSV output")
    options = parser.parse_args()
    version = run("SHOW server_version;")
    if version.split()[0] != "17.12":
        raise RuntimeError(f"Expected PostgreSQL 17.12, got {version}")
    table = f"ch15_balance_{uuid4().hex}"
    run(f"BEGIN; CREATE TABLE {table} (product_id int PRIMARY KEY, "
        "on_hand int NOT NULL CHECK (on_hand >= 0)); "
        f"INSERT INTO {table} SELECT product_id, on_hand FROM inventory WHERE product_id = 1; COMMIT;")
    try:
        results = []
        for isolation, expected in (("READ COMMITTED", "0"), ("REPEATABLE READ", "1")):
            run(f"UPDATE {table} SET on_hand = 1 WHERE product_id = 1;")
            outcome = read_transaction(table, isolation)
            if outcome != ("1", "0", expected, "0"):
                raise RuntimeError(f"Unexpected {isolation} observation: {outcome}")
            results.append((isolation, *outcome))
    finally:
        run(f"DROP TABLE {table};")
    output = io.StringIO()
    writer = csv.writer(output, lineterminator="\n")
    writer.writerow(("isolation", "reader_before", "writer_committed", "reader_after", "reader_fresh"))
    writer.writerows(results)
    csv_path = HERE / "02_isolation.csv"
    if options.capture:
        csv_path.write_text(output.getvalue(), encoding="utf-8", newline="\n")
    elif csv_path.read_text(encoding="utf-8") != output.getvalue():
        raise RuntimeError("The observed result differs from the saved CSV")
    print(f"Verified both isolation levels on PostgreSQL {version}.")


if __name__ == "__main__":
    main()
