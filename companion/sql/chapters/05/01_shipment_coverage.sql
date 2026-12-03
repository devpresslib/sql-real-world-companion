SELECT o.status, COUNT(*) AS orders,
       COUNT(s.order_id) AS shipped_orders,
       COUNT(*) - COUNT(s.order_id) AS unshipped_orders
FROM orders AS o
LEFT JOIN shipments AS s USING (order_id)
GROUP BY o.status
ORDER BY o.status;
