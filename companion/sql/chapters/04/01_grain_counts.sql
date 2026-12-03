SELECT o.status, COUNT(DISTINCT o.order_id) AS orders,
       COUNT(*) AS lines, SUM(i.quantity) AS units
FROM orders AS o
JOIN order_items AS i USING (order_id)
GROUP BY o.status
ORDER BY o.status;
