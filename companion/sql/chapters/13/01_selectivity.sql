SELECT COUNT(*) AS all_orders,
       COUNT(*) FILTER (WHERE customer_id = 1) AS one_customer,
       COUNT(*) FILTER (WHERE status = 'complete') AS completed
FROM orders;
