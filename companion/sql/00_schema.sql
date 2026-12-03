\set ON_ERROR_STOP on
BEGIN;
DO $$
BEGIN
    IF current_setting('server_version_num')::integer / 10000 <> 17 THEN
        RAISE EXCEPTION 'This lab requires PostgreSQL 17';
    END IF;
END;
$$;
CREATE TABLE IF NOT EXISTS categories (category_id integer PRIMARY KEY, name text NOT NULL UNIQUE);
CREATE TABLE IF NOT EXISTS suppliers (supplier_id integer PRIMARY KEY, name text NOT NULL);
CREATE TABLE IF NOT EXISTS customers (customer_id integer PRIMARY KEY, region text NOT NULL, email text);
CREATE TABLE IF NOT EXISTS products (
    product_id integer PRIMARY KEY, category_id integer NOT NULL REFERENCES categories,
    supplier_id integer NOT NULL REFERENCES suppliers, name text NOT NULL,
    price_cents integer NOT NULL CHECK (price_cents > 0)
);
CREATE TABLE IF NOT EXISTS orders (
    order_id integer PRIMARY KEY, customer_id integer NOT NULL REFERENCES customers,
    ordered_at timestamptz NOT NULL,
    status text NOT NULL CHECK (status IN ('complete', 'cancelled'))
);
CREATE TABLE IF NOT EXISTS order_items (
    order_id integer REFERENCES orders, line_no integer CHECK (line_no > 0),
    product_id integer NOT NULL REFERENCES products, quantity integer NOT NULL CHECK (quantity > 0),
    unit_price_cents integer NOT NULL CHECK (unit_price_cents > 0),
    PRIMARY KEY (order_id, line_no)
);
CREATE TABLE IF NOT EXISTS payments (
    payment_id integer PRIMARY KEY, order_id integer NOT NULL REFERENCES orders,
    amount_cents integer NOT NULL CHECK (amount_cents > 0),
    status text NOT NULL CHECK (status IN ('captured', 'refunded'))
);
CREATE TABLE IF NOT EXISTS shipments (
    order_id integer PRIMARY KEY REFERENCES orders, shipped_at timestamptz NOT NULL
);
CREATE TABLE IF NOT EXISTS inventory (
    product_id integer PRIMARY KEY REFERENCES products, on_hand integer NOT NULL CHECK (on_hand >= 0)
);
CREATE TABLE IF NOT EXISTS website_events (
    event_id integer PRIMARY KEY, customer_id integer REFERENCES customers,
    occurred_at timestamptz NOT NULL, properties jsonb NOT NULL
);
CREATE TABLE IF NOT EXISTS staging_orders (
    ingest_id integer PRIMARY KEY, order_id integer, customer_id integer,
    ordered_at timestamptz, received_at timestamptz NOT NULL, status text
);
CREATE TABLE IF NOT EXISTS dim_customer (
    customer_id integer PRIMARY KEY, region text NOT NULL
);
CREATE TABLE IF NOT EXISTS dim_product (
    product_id integer PRIMARY KEY, category_name text NOT NULL
);
CREATE TABLE IF NOT EXISTS dim_date (sale_date date PRIMARY KEY);
CREATE TABLE IF NOT EXISTS fact_sales (
    order_id integer, line_no integer, sale_date date NOT NULL REFERENCES dim_date,
    customer_id integer NOT NULL REFERENCES dim_customer,
    product_id integer NOT NULL REFERENCES dim_product,
    gross_cents bigint NOT NULL CHECK (gross_cents > 0), PRIMARY KEY (order_id, line_no)
);
CREATE TABLE IF NOT EXISTS pipeline_run_logs (
    run_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    completed_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    fact_rows bigint NOT NULL CHECK (fact_rows >= 0)
);
COMMIT;
