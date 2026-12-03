SELECT date_trunc('week', o.ordered_at AT TIME ZONE 'UTC')::date AS week_start,
       c.region, COUNT(*) AS line_count,
       SUM(i.quantity::bigint * i.unit_price_cents) AS gross_cents
FROM orders AS o
JOIN order_items AS i ON i.order_id = o.order_id
JOIN customers AS c ON c.customer_id = o.customer_id
WHERE o.status = 'complete'
  AND o.ordered_at >= TIMESTAMPTZ '2024-01-01 00:00:00+00'
  AND o.ordered_at < TIMESTAMPTZ '2024-01-08 00:00:00+00'
GROUP BY week_start, c.region
ORDER BY week_start, c.region;
