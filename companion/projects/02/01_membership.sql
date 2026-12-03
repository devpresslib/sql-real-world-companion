SELECT customer_id,
       date_trunc('month', MIN(ordered_at) AT TIME ZONE 'America/New_York')::date AS cohort_month
FROM orders
WHERE status = 'complete'
  AND ordered_at < TIMESTAMP '2024-04-01 00:00:00' AT TIME ZONE 'America/New_York'
GROUP BY customer_id
ORDER BY cohort_month, customer_id;
