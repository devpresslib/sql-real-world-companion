SELECT order_id,
       LAG(order_id) OVER history AS previous_id,
       LAG(net_amount, 1, 0) OVER history AS previous_amount
FROM pilot_orders
WINDOW history AS (
    PARTITION BY customer_id ORDER BY order_day DESC, order_id DESC
)
ORDER BY customer_id, order_day DESC, order_id DESC;
