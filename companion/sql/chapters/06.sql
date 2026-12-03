WITH customer_orders AS (
    SELECT customer_id, count(*) AS completed FROM orders
    WHERE status = 'complete' GROUP BY customer_id
)
SELECT customer_id, completed FROM customer_orders
WHERE completed > (SELECT avg(completed) FROM customer_orders)
ORDER BY completed DESC, customer_id;
