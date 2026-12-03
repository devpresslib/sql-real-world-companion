SELECT order_id, line_no, product_id, quantity, unit_price_cents,
       quantity::bigint * unit_price_cents AS gross_cents
FROM order_items
WHERE order_id = 1
ORDER BY line_no;
