SELECT customer_id, order_id, order_day,
       LAG(order_day) OVER history AS prev_day,
       order_day - LAG(order_day) OVER history AS days_since,
       LEAD(order_id) OVER history AS next_id,
       LAG(net_amount) OVER history AS prev_amount
FROM pilot_orders
WINDOW history AS (
    PARTITION BY customer_id ORDER BY order_day, order_id
)
ORDER BY customer_id, order_day, order_id;
