SELECT customer_id, order_id, order_day, net_amount
FROM pilot_orders
ORDER BY customer_id, order_day, order_id;
