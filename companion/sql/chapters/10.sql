SELECT o.order_id, i.line_no, (o.ordered_at AT TIME ZONE 'UTC')::date AS sale_date,
       i.quantity::bigint * i.unit_price_cents AS gross_cents
FROM orders o JOIN order_items i USING (order_id) WHERE o.status = 'complete'
ORDER BY o.order_id, i.line_no LIMIT 10;

\ir 10/01_candidate_facts.sql
\ir 10/02_version_matches.sql
