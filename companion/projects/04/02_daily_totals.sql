SELECT sale_date, COUNT(*) AS fact_rows, SUM(gross_cents) AS gross_cents
FROM fact_sales
GROUP BY sale_date
ORDER BY sale_date;
