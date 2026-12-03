WITH cursor(received_at, ingest_id) AS (
    VALUES (timestamptz '2024-01-01 06:00+00', 1)
)
SELECT s.ingest_id, s.order_id,
       to_char(s.received_at AT TIME ZONE 'UTC', 'YYYY-MM-DD HH24:MI') AS received_utc
FROM staging_orders AS s
CROSS JOIN cursor AS w
WHERE (s.received_at, s.ingest_id) > (w.received_at, w.ingest_id)
ORDER BY s.received_at, s.ingest_id;
