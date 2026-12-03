WITH order_lines AS (
    SELECT order_id, COUNT(*) AS line_count,
           SUM(quantity::bigint * unit_price_cents) AS gross_cents
    FROM order_items
    GROUP BY order_id
)
SELECT o.order_id, o.customer_id, c.region, o.ordered_at,
       COALESCE(i.line_count, 0) AS line_count, i.gross_cents
FROM orders AS o
LEFT JOIN order_lines AS i ON i.order_id = o.order_id
LEFT JOIN customers AS c ON c.customer_id = o.customer_id
WHERE o.status = 'complete'
  AND o.ordered_at >= TIMESTAMPTZ '2024-01-01 00:00:00+00'
  AND o.ordered_at < TIMESTAMPTZ '2024-01-08 00:00:00+00'
ORDER BY o.order_id;
