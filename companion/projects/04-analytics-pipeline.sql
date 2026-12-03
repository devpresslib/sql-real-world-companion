-- Full refresh for the isolated lab. The run log is append-only between fixture loads.
BEGIN;
SELECT pg_advisory_xact_lock(170313);
LOCK TABLE customers, products, categories, orders, order_items IN SHARE MODE;
TRUNCATE fact_sales, dim_customer, dim_product, dim_date;
INSERT INTO dim_customer SELECT customer_id, region FROM customers;
INSERT INTO dim_product SELECT product_id, c.name FROM products JOIN categories c USING (category_id);
INSERT INTO dim_date
SELECT DISTINCT (ordered_at AT TIME ZONE 'UTC')::date FROM orders WHERE status = 'complete';
INSERT INTO fact_sales
SELECT o.order_id, i.line_no, (o.ordered_at AT TIME ZONE 'UTC')::date,
       o.customer_id, i.product_id, i.quantity::bigint * i.unit_price_cents
FROM orders o JOIN order_items i USING (order_id) WHERE o.status = 'complete';
INSERT INTO pipeline_run_logs (fact_rows) SELECT count(*) FROM fact_sales;
COMMIT;
SELECT sale_date, sum(gross_cents) AS gross_cents FROM fact_sales
GROUP BY sale_date ORDER BY sale_date;
