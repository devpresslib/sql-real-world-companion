BEGIN;
CREATE TEMP TABLE partition_demo (event_id integer, event_date date NOT NULL)
PARTITION BY RANGE (event_date);
CREATE TEMP TABLE partition_jan PARTITION OF partition_demo FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');
CREATE TEMP TABLE partition_feb PARTITION OF partition_demo FOR VALUES FROM ('2024-02-01') TO ('2024-03-01');
INSERT INTO partition_demo VALUES (1, '2024-01-15'), (2, '2024-02-15');
EXPLAIN (COSTS OFF) SELECT event_id FROM partition_demo
WHERE event_date >= DATE '2024-02-01' AND event_date < DATE '2024-03-01';
EXPLAIN (COSTS OFF) SELECT event_id FROM partition_demo
WHERE date_trunc('month', event_date::timestamp) = TIMESTAMP '2024-02-01';
ROLLBACK;
