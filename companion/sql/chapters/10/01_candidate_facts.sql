SELECT o.order_id, i.line_no, o.customer_id, i.product_id,
       (o.ordered_at AT TIME ZONE 'UTC')::date AS sale_date,
       i.quantity::bigint * i.unit_price_cents AS gross_cents
FROM orders AS o
JOIN order_items AS i USING (order_id)
WHERE o.status = 'complete' AND o.order_id IN (1, 2)
ORDER BY o.order_id, i.line_no;
