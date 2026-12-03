WITH customer_export AS (
    SELECT customer_id FROM customers
    UNION ALL
    SELECT customer_id FROM customers WHERE customer_id = 1
), completed_lines AS (
    SELECT o.customer_id, i.quantity::bigint * i.unit_price_cents AS gross_cents
    FROM orders AS o
    JOIN order_items AS i ON i.order_id = o.order_id
    WHERE o.status = 'complete' AND o.customer_id = 1
)
SELECT '1. Baseline' AS input, COUNT(*) AS line_rows,
       SUM(gross_cents) AS gross_cents
FROM completed_lines
UNION ALL
SELECT '2. Clean customer', COUNT(*), SUM(l.gross_cents)
FROM completed_lines AS l
JOIN customers AS c ON c.customer_id = l.customer_id
UNION ALL
SELECT '3. Duplicate customer', COUNT(*), SUM(l.gross_cents)
FROM completed_lines AS l
JOIN customer_export AS c ON c.customer_id = l.customer_id
ORDER BY input;
