SELECT 'customers' AS relation, COUNT(*) AS rows FROM customers
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'staging_orders', COUNT(*) FROM staging_orders
ORDER BY relation;
