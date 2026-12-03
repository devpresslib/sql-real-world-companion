WITH RECURSIVE edges(parent_id, child_id) AS (
    VALUES (0, 1), (0, 2), (2, 3), (3, 2)
), walk(node_id, path) AS (
    SELECT 0, ARRAY[0]
    UNION ALL
    SELECT e.child_id, w.path || e.child_id
    FROM walk AS w
    JOIN edges AS e ON e.parent_id = w.node_id
    WHERE NOT (e.child_id = ANY(w.path))
)
SELECT w.node_id, COALESCE(c.name, 'Catalog') AS category,
       cardinality(w.path) - 1 AS depth
FROM walk AS w
LEFT JOIN categories AS c ON c.category_id = w.node_id
ORDER BY w.path;
