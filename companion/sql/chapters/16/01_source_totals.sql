WITH completed_lines AS (
    SELECT (orders.ordered_at AT TIME ZONE 'UTC')::date AS sale_date,
           orders.order_id, items.line_no,
           items.quantity::bigint * items.unit_price_cents AS gross_cents
    FROM orders JOIN order_items AS items USING (order_id)
    WHERE orders.status = 'complete'
)
SELECT sale_date, COUNT(DISTINCT order_id) AS orders,
       COUNT(*) AS lines, SUM(gross_cents) AS gross_cents
FROM completed_lines
GROUP BY sale_date
ORDER BY sale_date;
