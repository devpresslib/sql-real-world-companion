WITH customer_orders AS (
    SELECT customer_id, COUNT(*) AS completed
    FROM orders
    WHERE status = 'complete'
    GROUP BY customer_id
), baseline AS (
    SELECT AVG(completed) AS mean_completed FROM customer_orders
)
SELECT customer_id, completed,
       ROUND((SELECT mean_completed FROM baseline), 2) AS displayed_mean
FROM customer_orders
WHERE completed > (SELECT mean_completed FROM baseline)
ORDER BY completed DESC, customer_id
LIMIT 5;
