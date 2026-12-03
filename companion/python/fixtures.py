"""Emit a transactional psql fixture for the fictional Northstar Shop."""

import argparse
import csv
import json
import random
import sys
from datetime import UTC, datetime, timedelta, timezone


PROFILES = {"small": (24, 12, 120), "large": (10_000, 500, 250_000)}
TABLES = (
    "categories", "suppliers", "customers", "products", "orders", "order_items",
    "payments", "shipments", "inventory", "website_events", "staging_orders",
    "dim_customer", "dim_product", "dim_date", "fact_sales", "pipeline_run_logs",
)
BASE = datetime(2024, 1, 1, 5, tzinfo=UTC)


def copy_rows(output, table, rows):
    output.write(f"COPY public.{table} FROM STDIN WITH (FORMAT csv);\n")
    csv.writer(output, lineterminator="\n").writerows(rows)
    output.write("\\.\n")


def emit(output, profile, seed):
    customer_count, product_count, order_count = PROFILES[profile]
    rng = random.Random(seed)
    prices = [0] + [rng.randint(500, 12_000) for _ in range(product_count)]
    output.write("BEGIN;\nSELECT pg_advisory_xact_lock(170313);\n")
    output.write("TRUNCATE " + ", ".join(f"public.{table}" for table in TABLES))
    output.write(" RESTART IDENTITY;\n")
    copy_rows(output, "categories", enumerate(("Home", "Office", "Outdoors"), 1))
    copy_rows(output, "suppliers", enumerate(("Alder Supply", "Juniper Supply"), 1))
    copy_rows(output, "customers", (
        (i, ("East", "Central", "West")[i % 3],
         None if i % 6 == 0 else f"customer{i}@example.invalid")
        for i in range(1, customer_count + 1)
    ))
    copy_rows(output, "products", (
        (i, 1 + i % 3, 1 + i % 2, f"Product {i:03}", prices[i])
        for i in range(1, product_count + 1)
    ))

    def ordered_at(i):
        instant = BASE + timedelta(minutes=53 * i)
        return instant.astimezone(timezone(timedelta(hours=-5 if i % 2 else 9)))

    def line_items(i):
        for line in range(1, 2 + i % 3):
            product = 1 if (i + line) % 5 < 3 else 1 + (i * 7 + line) % product_count
            yield (i, line, product, 1 + (i + line) % 4, prices[product])

    copy_rows(output, "orders", (
        (i, 1 + (i * 11) % customer_count, ordered_at(i),
         "cancelled" if i % 10 == 0 else "complete")
        for i in range(1, order_count + 1)
    ))
    copy_rows(output, "order_items", (
        row for i in range(1, order_count + 1) for row in line_items(i)
    ))
    copy_rows(output, "payments", (
        (i, i, sum(row[3] * row[4] for row in line_items(i)),
         "refunded" if i % 11 == 0 else "captured")
        for i in range(1, order_count + 1) if i % 10
    ))
    copy_rows(output, "shipments", (
        (i, ordered_at(i) + timedelta(days=1))
        for i in range(1, order_count + 1) if i % 10 and i % 7
    ))
    copy_rows(output, "inventory", ((i, i % 17) for i in range(1, product_count + 1)))
    copy_rows(output, "website_events", (
        (i, None if i % 9 == 0 else 1 + i % customer_count, ordered_at(i),
         json.dumps({"kind": "cart" if i % 4 == 0 else "view", "channel": "web"}))
        for i in range(1, order_count * 2 + 1)
    ))
    copy_rows(output, "staging_orders", (
        (1, 1, 1, BASE, BASE + timedelta(hours=1), "complete"),
        (2, 1, 1, BASE, BASE + timedelta(hours=1), "complete"),
        (3, 2, 2, BASE, BASE + timedelta(days=4), "complete"),
        (4, 3, 3, BASE, BASE + timedelta(hours=1), "unknown"),
        (5, 4, customer_count + 1, BASE, BASE + timedelta(hours=1), "complete"),
        (6, 5, None, None, BASE, None),
    ))
    output.write("COMMIT;\nANALYZE;\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--profile", choices=PROFILES, default="small")
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--output", help="UTF-8 SQL file. Defaults to stdout.")
    args = parser.parse_args()
    if args.output:
        with open(args.output, "w", encoding="utf-8", newline="") as output:
            emit(output, args.profile, args.seed)
    else:
        sys.stdout.reconfigure(encoding="utf-8", newline="\n")
        emit(sys.stdout, args.profile, args.seed)


if __name__ == "__main__":
    main()
