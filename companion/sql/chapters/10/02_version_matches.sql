WITH versions(version_key, customer_id, region, valid_from, valid_to) AS (
    VALUES (101, 12, 'West', timestamptz '2024-01-01 00:00+00',
                            timestamptz '2024-01-01 06:00+00'),
           (102, 12, 'East', timestamptz '2024-01-01 06:00+00',
                            timestamptz 'infinity')
), selected AS (
    SELECT order_id, customer_id, ordered_at,
           ordered_at + interval '2 days' AS received_at
    FROM orders
    WHERE order_id = 1
)
SELECT s.order_id,
       to_char(s.ordered_at AT TIME ZONE 'UTC', 'YYYY-MM-DD HH24:MI') AS ordered_utc,
       to_char(s.received_at AT TIME ZONE 'UTC', 'YYYY-MM-DD HH24:MI') AS received_utc,
       v.version_key, v.region
FROM selected AS s
LEFT JOIN versions AS v
  ON v.customer_id = s.customer_id
 AND s.ordered_at >= v.valid_from
 AND s.ordered_at < v.valid_to
ORDER BY s.order_id, v.version_key;
