SELECT o.order_id, o.status, c.customer_id AS customer_id
FROM orders AS o
JOIN customers AS c USING (customer_id)
LEFT JOIN payments AS p
  ON p.order_id = o.order_id AND p.status = 'captured'
WHERE o.status = 'complete' AND p.payment_id IS NULL
ORDER BY o.order_id
LIMIT 5;
