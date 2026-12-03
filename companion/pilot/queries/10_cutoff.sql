WITH scored AS (
    SELECT customer_id, order_id, net_amount,
           RANK() OVER (
               PARTITION BY customer_id ORDER BY net_amount DESC
           ) AS amount_rank
    FROM pilot_orders
    WHERE net_amount IS NOT NULL
)
SELECT customer_id, order_id, net_amount, amount_rank
FROM scored
WHERE amount_rank <= 3
ORDER BY customer_id, amount_rank, order_id;
