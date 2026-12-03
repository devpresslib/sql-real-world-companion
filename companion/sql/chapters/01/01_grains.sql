SELECT 'customers' AS relation, COUNT(*) AS row_count FROM customers
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
ORDER BY relation;
