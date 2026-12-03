WITH days AS (
    SELECT day::date FROM generate_series(timestamp '2024-01-01', timestamp '2024-01-07', '1 day') day
), totals AS (
    SELECT (ordered_at AT TIME ZONE 'America/New_York')::date AS day, count(*) AS orders
    FROM orders GROUP BY 1
)
SELECT days.day, coalesce(totals.orders, 0) AS orders
FROM days LEFT JOIN totals USING (day) ORDER BY days.day;

\ir 08/01_calendar_sales.sql
\ir 08/02_dst_boundaries.sql
