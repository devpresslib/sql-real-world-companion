WITH days AS (
    SELECT date '2024-01-01' + day_offset AS local_day
    FROM generate_series(0, 6) AS offsets(day_offset)
), line_totals AS (
    SELECT order_id,
           SUM(quantity::bigint * unit_price_cents) AS gross_cents
    FROM order_items
    GROUP BY order_id
), daily AS (
    SELECT (o.ordered_at AT TIME ZONE 'America/New_York')::date AS local_day,
           COUNT(*) AS order_count,
           COUNT(l.order_id) AS priced_orders,
           SUM(l.gross_cents) AS gross_cents
    FROM orders AS o
    LEFT JOIN line_totals AS l USING (order_id)
    WHERE o.status = 'complete'
      AND o.ordered_at >= timestamp '2024-01-01' AT TIME ZONE 'America/New_York'
      AND o.ordered_at <  timestamp '2024-01-08' AT TIME ZONE 'America/New_York'
    GROUP BY 1
)
SELECT days.local_day,
       COALESCE(daily.order_count, 0) AS completed_orders,
       COALESCE(daily.priced_orders, 0) AS priced_orders,
       CASE WHEN daily.order_count IS NULL THEN 0
            ELSE daily.gross_cents END AS gross_cents
FROM days
LEFT JOIN daily USING (local_day)
ORDER BY days.local_day;
