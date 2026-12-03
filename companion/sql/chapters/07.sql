SELECT customer_id, order_id,
       row_number() OVER (PARTITION BY customer_id ORDER BY ordered_at, order_id) AS sequence,
       lag(ordered_at) OVER (PARTITION BY customer_id ORDER BY ordered_at, order_id) AS previous
FROM orders WHERE status = 'complete' ORDER BY customer_id, sequence LIMIT 10;
