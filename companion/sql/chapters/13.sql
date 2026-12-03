BEGIN;
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF) SELECT order_id FROM orders WHERE customer_id = 1;
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF) SELECT order_id FROM orders WHERE status = 'complete';
CREATE INDEX lab_orders_customer_idx ON orders (customer_id);
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF) SELECT order_id FROM orders WHERE customer_id = 1;
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF) SELECT order_id FROM orders WHERE status = 'complete';
ROLLBACK;
