SELECT o.customer_id, COUNT(DISTINCT o.order_id) AS completed_orders,
       SUM(i.quantity::bigint * i.unit_price_cents) AS gross_cents,
       ROUND(SUM(i.quantity::bigint * i.unit_price_cents)
             / COUNT(DISTINCT o.order_id), 2) AS gross_cents_per_order
FROM orders AS o
JOIN order_items AS i USING (order_id)
WHERE o.status = 'complete'
GROUP BY o.customer_id
HAVING COUNT(DISTINCT o.order_id) >= 4
ORDER BY gross_cents DESC, o.customer_id
LIMIT 5;
