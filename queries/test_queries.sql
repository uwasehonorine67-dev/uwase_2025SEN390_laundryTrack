
-- Query all Phase IV views plus join, GROUP BY and subquery checks.
SET DEFINE OFF
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

-- Cleaned preview: conversions, standard labels and repair flags.
SELECT source_order_code, customer_code, service_name, quantity, unit_price,
       revenue_amount, total_expense, revenue_recomputed
FROM vw_clean_laundry_orders
ORDER BY source_order_code
FETCH FIRST 10 ROWS ONLY;

-- Readable order report joining existing customer, branch and order tables
-- with item/payment aggregates.
SELECT order_id, source_order_code, customer_code, full_name, branch_name,
       order_status, order_total, paid_total, total_expense, gross_margin
FROM vw_order_report
WHERE source_order_code IS NOT NULL
ORDER BY order_date, source_order_code
FETCH FIRST 20 ROWS ONLY;

-- Daily summary view.
SELECT order_day, branch_name, order_count, revenue_total,
       payments_total, expense_total, gross_margin
FROM vw_daily_summary
ORDER BY order_day, branch_name
FETCH FIRST 20 ROWS ONLY;

-- Protected master-data view.
SELECT branch_id, branch_name, district
FROM vw_branch_readonly
ORDER BY branch_name;

-- Join and GROUP BY: imported service revenue and quantities.
SELECT s.service_name, COUNT(DISTINCT o.order_id) AS order_count,
       SUM(i.quantity) AS quantity_total,
       SUM(i.quantity * i.unit_price_snapshot) AS revenue_total
FROM services s
JOIN order_items i ON i.service_id = s.service_id
JOIN orders o ON o.order_id = i.order_id
WHERE o.source_order_code IS NOT NULL
GROUP BY s.service_name
ORDER BY revenue_total DESC;

-- Subquery: customers with an order above the average imported order value.
SELECT c.customer_code, c.full_name, COUNT(*) AS qualifying_orders
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
JOIN order_items i ON i.order_id = o.order_id
WHERE o.source_order_code IS NOT NULL
GROUP BY c.customer_code, c.full_name
HAVING AVG(i.quantity * i.unit_price_snapshot) >
       (SELECT AVG(i2.quantity * i2.unit_price_snapshot)
          FROM order_items i2
          JOIN orders o2 ON o2.order_id = i2.order_id
         WHERE o2.source_order_code IS NOT NULL);
