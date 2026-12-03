SELECT o.order_id, s.shipped_at
FROM orders AS o
LEFT JOIN shipments AS s USING (order_id)
WHERE o.order_id BETWEEN 5 AND 9
  AND s.shipped_at IS NULL
ORDER BY o.order_id;
