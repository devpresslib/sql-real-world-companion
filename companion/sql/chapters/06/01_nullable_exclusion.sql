SELECT '1. Raw NOT IN' AS method, COUNT(*) AS customers_found
FROM customers AS c
WHERE c.customer_id NOT IN (
    SELECT e.customer_id FROM website_events AS e
    WHERE e.properties ->> 'kind' = 'cart'
)
UNION ALL
SELECT '2. Correlated NOT EXISTS', COUNT(*)
FROM customers AS c
WHERE NOT EXISTS (
    SELECT 1 FROM website_events AS e
    WHERE e.customer_id = c.customer_id
      AND e.properties ->> 'kind' = 'cart'
)
ORDER BY method;
