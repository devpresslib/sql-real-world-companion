WITH bounds AS (
    SELECT DATE '2024-01-02' AS utc_day
), calendar_form AS (
    SELECT order_id FROM orders CROSS JOIN bounds
    WHERE (ordered_at AT TIME ZONE 'UTC')::date = utc_day
), range_form AS (
    SELECT order_id FROM orders CROSS JOIN bounds
    WHERE ordered_at >= utc_day::timestamp AT TIME ZONE 'UTC'
      AND ordered_at < (utc_day + 1)::timestamp AT TIME ZONE 'UTC'
), differences AS (
    (SELECT * FROM calendar_form EXCEPT ALL SELECT * FROM range_form)
    UNION ALL
    (SELECT * FROM range_form EXCEPT ALL SELECT * FROM calendar_form)
)
SELECT (SELECT COUNT(*) FROM calendar_form) AS calendar_rows,
       (SELECT COUNT(*) FROM range_form) AS range_rows,
       (SELECT COUNT(*) FROM differences) AS differences;
