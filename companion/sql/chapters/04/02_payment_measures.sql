SELECT COUNT(*) AS payments,
       COUNT(*) FILTER (WHERE status = 'refunded') AS refunds,
       COALESCE(SUM(amount_cents) FILTER (WHERE status = 'captured'), 0)
           AS captured_cents,
       COALESCE(SUM(amount_cents) FILTER (WHERE status = 'refunded'), 0)
           AS refunded_cents,
       ROUND(100.0 * COUNT(*) FILTER (WHERE status = 'refunded')
             / NULLIF(COUNT(*), 0), 2) AS refund_pct
FROM payments;
