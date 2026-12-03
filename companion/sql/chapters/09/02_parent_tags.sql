WITH tagged AS (
    SELECT event_id,
           CASE event_id
               WHEN 1 THEN ARRAY['campaign-a', 'mobile']::text[]
               WHEN 2 THEN ARRAY[]::text[]
               WHEN 3 THEN ARRAY['mobile', NULL]::text[]
           END AS tags
    FROM website_events
    WHERE event_id IN (1, 2, 3, 4)
)
SELECT e.event_id, t.slot, t.tag
FROM tagged AS e
LEFT JOIN LATERAL unnest(e.tags) WITH ORDINALITY AS t(tag, slot)
    ON true
ORDER BY e.event_id, t.slot;
