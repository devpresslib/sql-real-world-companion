WITH source_totals AS (
    SELECT order_id, SUM(quantity::bigint * unit_price_cents) AS gross_cents
    FROM order_items
    GROUP BY order_id
), eligible AS (
    SELECT o.order_id, s.gross_cents
    FROM orders AS o
    LEFT JOIN source_totals AS s USING (order_id)
    WHERE o.status = 'complete'
)
SELECT COUNT(*) AS eligible_orders,
       COUNT(*) FILTER (WHERE gross_cents IS NULL) AS missing_lines,
       COUNT(*) - COUNT(DISTINCT order_id) AS extra_order_rows,
       SUM(gross_cents) AS gross_cents
FROM eligible;
