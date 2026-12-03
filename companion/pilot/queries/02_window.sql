SELECT customer_id, order_id, net_amount,
       SUM(net_amount) OVER (PARTITION BY customer_id) AS customer_total
FROM pilot_orders
ORDER BY customer_id, order_id;
