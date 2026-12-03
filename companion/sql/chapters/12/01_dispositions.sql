WITH labeled AS (
    SELECT s.*,
           CASE
               WHEN s.order_id IS NULL OR s.order_id <= 0
                 OR s.customer_id IS NULL OR s.ordered_at IS NULL
                 OR s.status IS NULL THEN 'invalid'
               WHEN c.customer_id IS NULL THEN 'unknown_customer'
               WHEN s.status NOT IN ('complete', 'cancelled') THEN 'invalid'
               WHEN s.received_at - s.ordered_at > interval '24 hours' THEN 'late'
               ELSE 'on_time'
           END AS quality
    FROM staging_orders AS s
    LEFT JOIN customers AS c USING (customer_id)
), ranked AS (
    SELECT ingest_id,
           ROW_NUMBER() OVER (
               PARTITION BY order_id
               ORDER BY received_at DESC, ingest_id DESC
           ) AS precedence
    FROM labeled
    WHERE quality IN ('on_time', 'late')
)
SELECT l.ingest_id, l.order_id,
       CASE WHEN r.precedence > 1 THEN 'duplicate'
            ELSE l.quality END AS disposition,
       COALESCE(r.precedence = 1, false) AS accepted
FROM labeled AS l
LEFT JOIN ranked AS r USING (ingest_id)
ORDER BY l.ingest_id;
