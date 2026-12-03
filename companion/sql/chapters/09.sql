SELECT event_id, properties ->> 'kind' AS event_kind FROM website_events
WHERE properties @> '{"kind":"cart"}' ORDER BY event_id LIMIT 5;

\ir 09/01_typed_events.sql
\ir 09/02_parent_tags.sql
\ir 09/03_traverse_categories.sql
