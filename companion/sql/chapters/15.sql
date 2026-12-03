BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT product_id, on_hand FROM inventory WHERE product_id = 1 FOR UPDATE;
SAVEPOINT before_adjustment;
UPDATE inventory SET on_hand = on_hand + 1 WHERE product_id = 1;
ROLLBACK TO SAVEPOINT before_adjustment;
SELECT product_id, on_hand FROM inventory WHERE product_id = 1;
ROLLBACK;
