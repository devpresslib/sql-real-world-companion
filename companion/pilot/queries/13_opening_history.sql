WITH history AS (
    SELECT order_id, order_day,
           SUM(net_amount) OVER (ORDER BY order_day) AS through_day
    FROM pilot_orders
    WHERE customer_id = 10
)
SELECT order_id, through_day
FROM history
WHERE order_day = DATE '2025-01-03'
ORDER BY order_id;
