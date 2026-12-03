"""Load fixtures, run a lab SQL file, or validate the shared lab."""

import argparse
import os
from pathlib import Path
import subprocess
import tempfile

from fixtures import PROFILES, emit


ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", action="store_true", help="Use local psql and libpq PG* settings.")
    actions = parser.add_subparsers(dest="action", required=True)
    for name in ("load", "test"):
        action = actions.add_parser(name)
        action.add_argument("--profile", choices=PROFILES, default="small")
        action.add_argument("--seed", type=int, default=42)
    actions.add_parser("run").add_argument("file", help="SQL path relative to companion/")
    args = parser.parse_args()
    env = os.environ.copy()
    if args.host:
        env.setdefault("PGHOST", "127.0.0.1")
        env.setdefault("PGPORT", "5432")
        env.setdefault("PGDATABASE", "lab")
        env.setdefault("PGUSER", "lab")
        command = ["psql"]
    else:
        command = ["docker", "compose", "exec", "-T", "-w", "/lab", "db",
                   "psql", "-U", "lab", "-d", "lab"]
    command += ["-X", "-v", "ON_ERROR_STOP=1", "-c",
                "SET TIME ZONE 'UTC'; SET search_path TO public;"]

    def psql(*options, stdin=None):
        subprocess.run(command + list(options), cwd=ROOT, env=env,
                       stdin=stdin, check=True)

    if args.action == "run":
        path = (ROOT / args.file).resolve()
        if not path.is_relative_to(ROOT) or not path.is_file() or path.suffix != ".sql":
            parser.error("provide an existing SQL file inside companion/")
        psql("-f", path.relative_to(ROOT).as_posix())
        return

    psql("-f", "sql/00_schema.sql")
    with tempfile.TemporaryFile(mode="w+", encoding="utf-8", newline="") as fixture:
        emit(fixture, args.profile, args.seed)
        fixture.seek(0)
        psql("-f", "-", stdin=fixture)
    if args.action == "test":
        sql_files = sorted((ROOT / "sql/chapters").glob("*.sql"))
        sql_files.extend(sorted((ROOT / "projects").glob("*.sql")))
        for path in sql_files:
            print(f"Running {path.relative_to(ROOT).as_posix()}", flush=True)
            # Suppress result rows during the smoke test, including the large profile.
            psql("-o", os.devnull if args.host else "/dev/null",
                 "-f", path.relative_to(ROOT).as_posix())
        psql("-v", f"expected_orders={PROFILES[args.profile][2]}",
             "-f", "tests/invariants.sql")


if __name__ == "__main__":
    main()
