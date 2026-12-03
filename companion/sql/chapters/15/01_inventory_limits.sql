SELECT product_id, on_hand,
       on_hand >= 1 AS can_reserve_one,
       on_hand >= 2 AS can_reserve_two
FROM inventory
WHERE product_id IN (1, 2, 3)
ORDER BY product_id;
