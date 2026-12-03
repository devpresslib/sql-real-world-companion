WITH activity AS (
    SELECT DISTINCT customer_id,
           date_trunc('month', ordered_at AT TIME ZONE 'America/New_York')::date AS active_month
    FROM orders
    WHERE status = 'complete'
      AND ordered_at < TIMESTAMP '2024-04-01 00:00:00' AT TIME ZONE 'America/New_York'
), membership AS (
    SELECT customer_id, MIN(active_month) AS cohort_month
    FROM activity
    GROUP BY customer_id
), counts AS (
    SELECT m.cohort_month, a.active_month, COUNT(*) AS active_customers
    FROM membership AS m JOIN activity AS a USING (customer_id)
    GROUP BY m.cohort_month, a.active_month
), cohorts AS (
    SELECT cohort_month, COUNT(*) AS cohort_size FROM membership GROUP BY cohort_month
), periods AS (
    SELECT c.cohort_month, c.cohort_size, m.month_start::date AS active_month,
           (m.ordinality - 1) AS month_offset
    FROM cohorts AS c
    CROSS JOIN LATERAL generate_series(c.cohort_month::timestamp,
        TIMESTAMP '2024-03-01 00:00:00', INTERVAL '1 month')
        WITH ORDINALITY AS m(month_start, ordinality)
)
SELECT p.cohort_month, p.month_offset, p.cohort_size,
       COALESCE(c.active_customers, 0) AS active_customers,
       ROUND(COALESCE(c.active_customers, 0) * 100.0 / p.cohort_size, 2) AS retention_pct
FROM periods AS p
LEFT JOIN counts AS c USING (cohort_month, active_month)
ORDER BY p.cohort_month, p.month_offset;
