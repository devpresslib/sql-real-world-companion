SELECT o.status, count(*) AS orders, count(s.order_id) AS shipped
FROM orders o LEFT JOIN shipments s USING (order_id)
GROUP BY o.status ORDER BY o.status;
