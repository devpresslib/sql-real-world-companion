WITH eligible AS (
    SELECT s.*
    FROM staging_orders AS s
    JOIN customers AS c USING (customer_id)
    WHERE s.order_id > 0
      AND s.ordered_at IS NOT NULL
      AND s.status IN ('complete', 'cancelled')
), ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY order_id
               ORDER BY received_at DESC, ingest_id DESC
           ) AS precedence
    FROM eligible
)
SELECT ingest_id, order_id, precedence,
       received_at - ordered_at > interval '24 hours' AS late
FROM ranked
ORDER BY order_id, precedence;
