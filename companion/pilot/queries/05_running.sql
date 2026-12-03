SELECT order_id, order_day, net_amount,
       SUM(net_amount) OVER (ORDER BY order_day) AS through_day,
       SUM(net_amount) OVER (
           ORDER BY order_day, order_id
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS through_order
FROM pilot_orders
WHERE customer_id = 10
ORDER BY order_day, order_id;
