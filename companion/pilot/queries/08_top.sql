WITH candidates AS (
    SELECT order_id, customer_id, net_amount,
           ROW_NUMBER() OVER (
               PARTITION BY customer_id ORDER BY net_amount DESC, order_id
           ) AS slot
    FROM pilot_orders
    WHERE net_amount IS NOT NULL
)
SELECT customer_id, order_id, net_amount, slot
FROM candidates
WHERE slot <= 2
ORDER BY customer_id, slot;
