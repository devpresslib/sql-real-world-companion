SELECT ingest_id, concat_ws(', ',
    CASE WHEN s.order_id IS NULL OR s.customer_id IS NULL OR s.ordered_at IS NULL
              OR s.status IS NULL THEN 'required field missing' END,
    CASE WHEN s.order_id <= 0 THEN 'invalid order ID' END,
    CASE WHEN s.customer_id IS NOT NULL AND c.customer_id IS NULL THEN 'unknown customer' END,
    CASE WHEN s.status IS NOT NULL AND s.status NOT IN ('complete', 'cancelled') THEN 'invalid status' END
) AS issues
FROM staging_orders s LEFT JOIN customers c USING (customer_id)
WHERE c.customer_id IS NULL OR s.ordered_at IS NULL OR s.order_id IS NULL OR s.order_id <= 0
   OR s.status IS NULL OR s.status NOT IN ('complete', 'cancelled')
ORDER BY ingest_id;

\ir 12/01_dispositions.sql
\ir 12/02_order_checks.sql
