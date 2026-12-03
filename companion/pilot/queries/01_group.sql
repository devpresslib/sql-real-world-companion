SELECT customer_id, SUM(net_amount) AS customer_total
FROM pilot_orders
GROUP BY customer_id
ORDER BY customer_id;
