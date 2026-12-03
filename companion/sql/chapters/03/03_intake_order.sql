SELECT ingest_id, order_id, received_at
FROM staging_orders
ORDER BY received_at, ingest_id
LIMIT 4;
