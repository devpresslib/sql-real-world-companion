-- Each row summarizes one order's fulfillment and money movement.
SELECT o.order_id, o.status AS order_status, s.shipped_at,
       COALESCE(p.captured_cents, 0) AS captured_cents,
       COALESCE(p.refunded_cents, 0) AS refunded_cents
FROM orders o LEFT JOIN shipments s USING (order_id)
LEFT JOIN (
    SELECT order_id,
           sum(amount_cents) FILTER (WHERE status = 'captured') AS captured_cents,
           sum(amount_cents) FILTER (WHERE status = 'refunded') AS refunded_cents
    FROM payments GROUP BY order_id
) p USING (order_id)
ORDER BY o.order_id;
