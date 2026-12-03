WITH eligible_orders AS (
    SELECT order_id, customer_id,
           DATE_TRUNC('week', ordered_at AT TIME ZONE 'UTC')::date
               AS week_start
    FROM orders
    WHERE status = 'complete'
), eligible_lines AS (
    SELECT o.week_start, o.customer_id, i.order_id, i.line_no,
           i.quantity::bigint * i.unit_price_cents AS gross_cents
    FROM eligible_orders AS o JOIN order_items AS i USING (order_id)
), source_weeks AS (
    SELECT week_start, COUNT(*) AS lines, SUM(gross_cents) AS gross_cents
    FROM eligible_lines GROUP BY week_start
), regional AS (
    SELECT l.week_start, c.region, COUNT(*) AS lines,
           SUM(l.gross_cents) AS gross_cents
    FROM eligible_lines AS l JOIN customers AS c USING (customer_id)
    GROUP BY l.week_start, c.region
), report_weeks AS (
    SELECT week_start, SUM(lines) AS lines, SUM(gross_cents) AS gross_cents
    FROM regional GROUP BY week_start
)
SELECT week_start, s.lines AS source_lines, r.lines AS report_lines,
       s.gross_cents AS source_cents, r.gross_cents AS report_cents
FROM source_weeks AS s FULL JOIN report_weeks AS r USING (week_start)
ORDER BY week_start;
