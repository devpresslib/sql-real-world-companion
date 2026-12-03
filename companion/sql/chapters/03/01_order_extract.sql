SELECT order_id, customer_id, ordered_at
FROM orders
WHERE status = 'complete'
  AND ordered_at >= TIMESTAMPTZ '2024-01-01 05:00:00+00'
  AND ordered_at < TIMESTAMPTZ '2024-01-01 12:00:00+00'
ORDER BY ordered_at, order_id
LIMIT 5;
