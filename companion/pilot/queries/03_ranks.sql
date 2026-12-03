SELECT customer_id, order_id, net_amount,
       ROW_NUMBER() OVER (
           PARTITION BY customer_id
           ORDER BY net_amount DESC NULLS LAST, order_id
       ) AS slot,
       RANK() OVER by_amount AS amount_rank,
       DENSE_RANK() OVER by_amount AS amount_band
FROM pilot_orders
WINDOW by_amount AS (
    PARTITION BY customer_id ORDER BY net_amount DESC NULLS LAST
)
ORDER BY customer_id, slot;
