SELECT order_id, order_day,
       COUNT(*) OVER recent AS frame_rows,
       COUNT(net_amount) OVER recent AS known_amounts,
       ROUND(AVG(net_amount) OVER recent, 2) AS moving_avg
FROM pilot_orders
WHERE customer_id = 10
WINDOW recent AS (
    ORDER BY order_day, order_id
    ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
)
ORDER BY order_day, order_id;
