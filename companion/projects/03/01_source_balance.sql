SELECT COUNT(*) AS expected_fact_rows,
       COUNT(DISTINCT (i.order_id, i.line_no)) AS distinct_fact_keys,
       COUNT(DISTINCT (o.ordered_at AT TIME ZONE 'UTC')::date) AS observed_sale_dates,
       SUM(i.quantity::bigint * i.unit_price_cents) AS expected_gross_cents
FROM orders AS o JOIN order_items AS i USING (order_id)
WHERE o.status = 'complete';
