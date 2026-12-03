SELECT order_id, order_day,
       COUNT(*) OVER (
           ORDER BY order_day
           RANGE BETWEEN INTERVAL '2 days' PRECEDING AND CURRENT ROW
       ) AS orders_in_3_dates,
       COUNT(*) OVER (
           ORDER BY order_day
           GROUPS BETWEEN 1 PRECEDING AND CURRENT ROW
       ) AS orders_in_2_observed_dates
FROM pilot_orders
WHERE customer_id = 10
ORDER BY order_day, order_id;
