
WHENEVER SQLERROR EXIT SQL.SQLCODE
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

MERGE INTO branches target
USING (
  SELECT DISTINCT branch_name, district
  FROM vw_clean_laundry_orders
) source
ON (target.branch_name = source.branch_name)
WHEN MATCHED THEN UPDATE SET target.district = source.district
WHEN NOT MATCHED THEN INSERT (branch_name, district)
  VALUES (source.branch_name, source.district);

MERGE INTO customers target
USING (
  SELECT DISTINCT customer_code, full_name
  FROM vw_clean_laundry_orders
) source
ON (target.customer_code = source.customer_code)
WHEN MATCHED THEN UPDATE SET target.full_name = source.full_name
WHEN NOT MATCHED THEN INSERT (customer_code, full_name)
  VALUES (source.customer_code, source.full_name);

MERGE INTO services target
USING (
  SELECT service_name, MAX(unit_price) AS current_price
  FROM vw_clean_laundry_orders
  GROUP BY service_name
) source
ON (target.service_name = source.service_name)
WHEN MATCHED THEN UPDATE SET target.current_price = source.current_price
WHEN NOT MATCHED THEN INSERT
  (service_name, description, current_price, active)
  VALUES (source.service_name, 'Imported source service',
          source.current_price, 'Y');

MERGE INTO orders target
USING (
  SELECT source_order_code, customer_code, branch_name, order_date,
         pickup_date, customer_type, total_expense
  FROM vw_clean_laundry_orders
) source
ON (target.source_order_code = source.source_order_code)
WHEN MATCHED THEN UPDATE SET
  target.customer_id = (SELECT c.customer_id FROM customers c
                        WHERE c.customer_code = source.customer_code),
  target.branch_id = (SELECT b.branch_id FROM branches b
                      WHERE b.branch_name = source.branch_name),
  target.order_date = CAST(source.order_date AS TIMESTAMP),
  target.pickup_date = source.pickup_date,
  target.order_status = CASE WHEN source.pickup_date IS NULL
                             THEN 'IN_PROGRESS' ELSE 'COLLECTED' END,
  target.customer_type = source.customer_type,
  target.total_expense = source.total_expense
WHEN NOT MATCHED THEN INSERT
  (source_order_code, customer_id, branch_id, order_date, pickup_date,
   order_status, customer_type, total_expense)
  VALUES (
    source.source_order_code,
    (SELECT c.customer_id FROM customers c
     WHERE c.customer_code = source.customer_code),
    (SELECT b.branch_id FROM branches b
     WHERE b.branch_name = source.branch_name),
    CAST(source.order_date AS TIMESTAMP),
    source.pickup_date,
    CASE WHEN source.pickup_date IS NULL
         THEN 'IN_PROGRESS' ELSE 'COLLECTED' END,
    source.customer_type,
    source.total_expense
  );

MERGE INTO order_items target
USING (
  SELECT o.order_id, s.service_id, clean.quantity, clean.unit_price
  FROM vw_clean_laundry_orders clean
  JOIN orders o ON o.source_order_code = clean.source_order_code
  JOIN services s ON s.service_name = clean.service_name
) source
ON (target.order_id = source.order_id AND target.service_id = source.service_id)
WHEN MATCHED THEN UPDATE SET
  target.quantity = source.quantity,
  target.unit_price_snapshot = source.unit_price
WHEN NOT MATCHED THEN INSERT
  (order_id, service_id, quantity, unit_price_snapshot)
  VALUES (source.order_id, source.service_id, source.quantity, source.unit_price);

MERGE INTO payments target
USING (
  SELECT o.order_id, clean.order_date, clean.revenue_amount,
         clean.payment_method, clean.source_order_code
  FROM vw_clean_laundry_orders clean
  JOIN orders o ON o.source_order_code = clean.source_order_code
) source
ON (target.reference = source.source_order_code)
WHEN MATCHED THEN UPDATE SET
  target.order_id = source.order_id,
  target.payment_date = CAST(source.order_date AS TIMESTAMP),
  target.amount = source.revenue_amount,
  target.payment_method = source.payment_method
WHEN NOT MATCHED THEN INSERT
  (order_id, payment_date, amount, payment_method, reference)
  VALUES (source.order_id, CAST(source.order_date AS TIMESTAMP),
          source.revenue_amount, source.payment_method, source.source_order_code);

MERGE INTO collections target
USING (
  SELECT o.order_id, clean.pickup_date
  FROM vw_clean_laundry_orders clean
  JOIN orders o ON o.source_order_code = clean.source_order_code
  WHERE clean.pickup_date IS NOT NULL
) source
ON (target.order_id = source.order_id)
WHEN MATCHED THEN UPDATE SET target.collected_at = source.pickup_date
WHEN NOT MATCHED THEN INSERT (order_id, collected_at)
  VALUES (source.order_id, source.pickup_date);

COMMIT;

SELECT 'CUSTOMERS_WITH_SOURCE_CODE' AS table_name,
       COUNT(*) AS source_row_count FROM customers WHERE customer_code IS NOT NULL
UNION ALL SELECT 'BRANCHES', COUNT(*) FROM branches
UNION ALL SELECT 'ORDERS_WITH_SOURCE_CODE', COUNT(*) FROM orders
  WHERE source_order_code IS NOT NULL
UNION ALL SELECT 'ORDER_ITEMS_WITH_SOURCE_ORDER', COUNT(*)
  FROM order_items i JOIN orders o ON o.order_id = i.order_id
  WHERE o.source_order_code IS NOT NULL
UNION ALL SELECT 'PAYMENTS_WITH_SOURCE_REFERENCE', COUNT(*)
  FROM payments p JOIN orders o ON o.source_order_code = p.reference
UNION ALL SELECT 'COLLECTIONS_WITH_SOURCE_ORDER', COUNT(*)
  FROM collections c JOIN orders o ON o.order_id = c.order_id
  WHERE o.source_order_code IS NOT NULL
ORDER BY 1;
