WITH classified AS (
    SELECT s.ingest_id, s.order_id, s.received_at,
           CASE WHEN s.order_id IS NULL OR s.order_id <= 0 OR s.customer_id IS NULL
                     OR s.ordered_at IS NULL OR s.status IS NULL THEN 'invalid'
                WHEN c.customer_id IS NULL THEN 'unknown customer'
                WHEN s.status NOT IN ('complete', 'cancelled') THEN 'invalid'
                WHEN s.received_at - s.ordered_at > interval '24 hours' THEN 'late'
                ELSE 'on time' END AS quality
    FROM staging_orders s LEFT JOIN customers c USING (customer_id)
), ranked AS (
    SELECT *, row_number() OVER (
        PARTITION BY order_id ORDER BY received_at DESC, ingest_id DESC
    ) AS precedence
    FROM classified WHERE quality IN ('on time', 'late')
)
SELECT c.ingest_id, c.order_id,
       CASE WHEN r.precedence > 1 THEN 'duplicate' ELSE c.quality END AS disposition
FROM classified c LEFT JOIN ranked r USING (ingest_id)
ORDER BY c.ingest_id;
