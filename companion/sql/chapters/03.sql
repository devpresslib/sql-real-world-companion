SELECT customer_id, region FROM customers WHERE email IS NULL ORDER BY customer_id;
SELECT order_id, ordered_at FROM orders WHERE status = 'complete'
ORDER BY ordered_at, order_id LIMIT 5;
