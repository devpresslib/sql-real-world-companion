-- psql supplies expected_orders from the selected fixture profile.
SELECT set_config('lab.expected_orders', :'expected_orders', false);
DO $$
BEGIN
    IF current_setting('server_version_num')::integer / 10000 <> 17 THEN
        RAISE EXCEPTION 'Expected PostgreSQL 17';
    END IF;
    IF (SELECT count(*) FROM orders) <> current_setting('lab.expected_orders')::integer
        OR (SELECT count(*) FROM website_events) <> 2 * current_setting('lab.expected_orders')::integer
        OR (SELECT count(*) FROM order_items) <> 2 * current_setting('lab.expected_orders')::integer THEN
        RAISE EXCEPTION 'Unexpected fixture row counts';
    END IF;
    IF NOT EXISTS (SELECT FROM customers WHERE email IS NULL)
        OR NOT EXISTS (SELECT FROM payments WHERE status = 'refunded')
        OR NOT EXISTS (SELECT FROM orders WHERE status = 'cancelled')
        OR NOT EXISTS (SELECT FROM staging_orders GROUP BY order_id HAVING count(*) > 1)
        OR NOT EXISTS (SELECT FROM staging_orders WHERE received_at - ordered_at > interval '24 hours')
        OR NOT EXISTS (SELECT FROM staging_orders WHERE status = 'unknown')
        OR NOT EXISTS (SELECT FROM staging_orders s LEFT JOIN customers c USING (customer_id)
                       WHERE s.customer_id IS NOT NULL AND c.customer_id IS NULL)
        OR (SELECT count(*) FROM order_items WHERE product_id = 1) <= (SELECT count(*) FROM order_items) / 2 THEN
        RAISE EXCEPTION 'Expected data quality cases or product skew missing';
    END IF;
    IF EXISTS (
        WITH expected AS (
            SELECT o.order_id, i.line_no, (o.ordered_at AT TIME ZONE 'UTC')::date AS sale_date,
                   o.customer_id, i.product_id, i.quantity::bigint * i.unit_price_cents AS gross_cents
            FROM orders o JOIN order_items i USING (order_id)
            WHERE o.status = 'complete'
        )
        SELECT FROM expected e FULL JOIN fact_sales f USING (order_id, line_no)
        WHERE e.order_id IS NULL OR f.order_id IS NULL
           OR (e.sale_date, e.customer_id, e.product_id, e.gross_cents)
                IS DISTINCT FROM (f.sale_date, f.customer_id, f.product_id, f.gross_cents)
    ) THEN
        RAISE EXCEPTION 'Capstone facts do not reconcile with completed order lines';
    END IF;
    IF (SELECT count(*) FROM pipeline_run_logs) <> 2
        OR EXISTS (SELECT FROM pipeline_run_logs WHERE fact_rows <> (SELECT count(*) FROM fact_sales)) THEN
        RAISE EXCEPTION 'Expected two consistent capstone runs';
    END IF;
END;
$$;
