SELECT o.order_id, COUNT(*) AS joined_rows,
       SUM(p.amount_cents) AS repeated_cents,
       MAX(p.amount_cents) AS one_payment_cents
FROM orders AS o
JOIN order_items AS i USING (order_id)
JOIN payments AS p USING (order_id)
WHERE o.order_id BETWEEN 1 AND 3
GROUP BY o.order_id
ORDER BY o.order_id;
