WITH sample AS (
    SELECT event_id, customer_id,
           CASE event_id
               WHEN 1 THEN properties || '{"item_count": 2}'::jsonb
               WHEN 2 THEN properties || '{"item_count": null}'::jsonb
               WHEN 3 THEN properties || '{"item_count": "2"}'::jsonb
               ELSE properties
           END AS properties
    FROM website_events
    WHERE event_id IN (1, 2, 3, 4, 9)
)
SELECT event_id,
       customer_id IS NULL AS anonymous,
       properties ->> 'kind' AS event_kind,
       CASE WHEN NOT (properties ? 'item_count') THEN 'missing'
            WHEN jsonb_typeof(properties -> 'item_count') = 'number'
                THEN 'number'
            ELSE jsonb_typeof(properties -> 'item_count') END AS value_type,
       CASE WHEN jsonb_typeof(properties -> 'item_count') = 'number'
            THEN (properties ->> 'item_count')::numeric END AS item_count
FROM sample
ORDER BY event_id;
