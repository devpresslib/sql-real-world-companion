WITH ranked AS (
    SELECT s.*, row_number() OVER (
        PARTITION BY order_id ORDER BY received_at DESC, ingest_id DESC
    ) AS precedence
    FROM staging_orders s JOIN customers c USING (customer_id)
    WHERE order_id > 0 AND ordered_at IS NOT NULL AND status IN ('complete', 'cancelled')
)
SELECT ingest_id, order_id, received_at - ordered_at AS delivery_lag
FROM ranked WHERE precedence = 1 ORDER BY order_id;

\ir 11/01_ranked_ingest.sql
\ir 11/02_receipt_cursor.sql
\ir 11/03_replay_demo.sql
