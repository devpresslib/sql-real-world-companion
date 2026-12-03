WITH totals AS (
    SELECT date_trunc('week', o.ordered_at AT TIME ZONE 'America/New_York')::date AS week,
           i.product_id, sum(i.quantity::bigint * i.unit_price_cents) AS gross_cents
    FROM orders o JOIN order_items i USING (order_id)
    WHERE o.status = 'complete'
    GROUP BY 1, 2
), ranked AS (
    SELECT *, row_number() OVER (PARTITION BY week ORDER BY gross_cents DESC, product_id) AS position
    FROM totals
)
SELECT * FROM ranked WHERE position <= 3 ORDER BY week, position;
