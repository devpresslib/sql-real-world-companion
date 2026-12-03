SELECT COUNT(*) AS row_count, COUNT(net_amount) AS priced_count
FROM pilot_orders
WHERE customer_id = 10;
