SELECT status, count(*) AS payment_count, sum(amount_cents) AS amount_cents
FROM payments GROUP BY status ORDER BY status;
