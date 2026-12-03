WITH eligible_orders AS (
    SELECT order_id, customer_id
    FROM orders
    WHERE status = 'complete'
      AND ordered_at >= TIMESTAMPTZ '2024-01-01 00:00:00+00'
      AND ordered_at < TIMESTAMPTZ '2024-01-08 00:00:00+00'
), source_lines AS (
    SELECT o.customer_id, i.quantity::bigint * i.unit_price_cents AS gross_cents
    FROM eligible_orders AS o
    JOIN order_items AS i ON i.order_id = o.order_id
), enriched_lines AS (
    SELECT s.gross_cents
    FROM source_lines AS s JOIN customers AS c ON c.customer_id = s.customer_id
)
SELECT (SELECT COUNT(*) FROM eligible_orders) AS eligible_orders,
       (SELECT COUNT(*) FROM eligible_orders AS o
        WHERE NOT EXISTS (SELECT 1 FROM order_items AS i WHERE i.order_id = o.order_id))
           AS orders_without_lines,
       (SELECT COUNT(*) FROM source_lines) AS source_lines,
       (SELECT COUNT(*) FROM enriched_lines) AS enriched_lines,
       (SELECT SUM(gross_cents) FROM source_lines) AS source_gross_cents,
       (SELECT SUM(gross_cents) FROM enriched_lines) AS enriched_gross_cents;
