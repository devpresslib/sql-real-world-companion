SELECT customer_id, order_id,
       FIRST_VALUE(order_id) OVER history AS first_id,
       LAST_VALUE(order_id) OVER history AS last_so_far,
       LAST_VALUE(order_id) OVER whole_history AS last_id
FROM pilot_orders
WINDOW history AS (
    PARTITION BY customer_id ORDER BY order_day, order_id
),
whole_history AS (
    history ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
)
ORDER BY customer_id, order_day, order_id;
