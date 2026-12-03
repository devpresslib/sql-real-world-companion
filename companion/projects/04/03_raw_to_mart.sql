WITH source_receipts AS (
    SELECT order_id * 10 + 2 AS ingest_id, order_id, customer_id, ordered_at,
           ordered_at + INTERVAL '1 hour' AS received_at, status
    FROM orders
    UNION ALL
    SELECT 11, order_id, customer_id, ordered_at, ordered_at + INTERVAL '30 minutes', status
    FROM orders WHERE order_id = 1
    UNION ALL
    SELECT 13, order_id, customer_id, ordered_at, ordered_at + INTERVAL '2 hours', 'unknown'
    FROM orders WHERE order_id = 1
), ranked_valid AS (
    SELECT r.*, ROW_NUMBER() OVER (
               PARTITION BY r.order_id ORDER BY r.received_at DESC, r.ingest_id DESC
           ) AS precedence
    FROM source_receipts AS r
    WHERE r.status IN ('complete', 'cancelled') AND r.ordered_at IS NOT NULL
      AND EXISTS (SELECT 1 FROM customers AS c WHERE c.customer_id = r.customer_id)
), curated AS (
    SELECT ingest_id, order_id, customer_id, ordered_at
    FROM ranked_valid
    WHERE precedence = 1 AND status = 'complete'
)
SELECT o.ingest_id, i.order_id, i.line_no, (o.ordered_at AT TIME ZONE 'UTC')::date AS sale_date,
       o.customer_id, i.product_id, i.quantity::bigint * i.unit_price_cents AS gross_cents
FROM curated AS o JOIN order_items AS i USING (order_id)
ORDER BY i.order_id, i.line_no;
