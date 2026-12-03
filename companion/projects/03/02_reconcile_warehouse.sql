WITH source_lines AS (
    SELECT i.order_id, i.line_no, (o.ordered_at AT TIME ZONE 'UTC')::date AS sale_date,
           o.customer_id, i.product_id, i.quantity::bigint * i.unit_price_cents AS gross_cents
    FROM orders AS o JOIN order_items AS i USING (order_id)
    WHERE o.status = 'complete'
), missing_or_wrong AS (
    SELECT * FROM source_lines EXCEPT ALL SELECT * FROM fact_sales
), extra_or_wrong AS (
    SELECT * FROM fact_sales EXCEPT ALL SELECT * FROM source_lines
)
SELECT (SELECT COUNT(*) FROM source_lines) AS source_rows,
       (SELECT COUNT(*) FROM fact_sales) AS fact_rows,
       (SELECT COUNT(*) FROM missing_or_wrong) AS missing_or_wrong,
       (SELECT COUNT(*) FROM extra_or_wrong) AS extra_or_wrong;
