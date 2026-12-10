
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET PAGESIZE 100
SET LINESIZE 180
SET SERVEROUTPUT ON
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

SELECT 'RAW_LAUNDRY_ORDERS_STG' AS table_name, COUNT(*) AS row_count
FROM raw_laundry_orders_stg
UNION ALL SELECT 'CUSTOMERS_WITH_SOURCE_CODE', COUNT(*)
FROM customers WHERE customer_code IS NOT NULL
UNION ALL SELECT 'BRANCHES', COUNT(*) FROM branches
UNION ALL SELECT 'ORDERS_WITH_SOURCE_CODE', COUNT(*)
FROM orders WHERE source_order_code IS NOT NULL
UNION ALL SELECT 'ORDER_ITEMS_WITH_SOURCE_ORDER', COUNT(*)
FROM order_items i JOIN orders o ON o.order_id = i.order_id
WHERE o.source_order_code IS NOT NULL
UNION ALL SELECT 'PAYMENTS_WITH_SOURCE_REFERENCE', COUNT(*)
FROM payments p JOIN orders o ON o.source_order_code = p.reference
UNION ALL SELECT 'COLLECTIONS_WITH_SOURCE_ORDER', COUNT(*)
FROM collections c JOIN orders o ON o.order_id = c.order_id
WHERE o.source_order_code IS NOT NULL
ORDER BY 1;

SELECT
  (SELECT COUNT(*) FROM raw_laundry_orders_stg)
    - (SELECT COUNT(*) FROM orders WHERE source_order_code IS NOT NULL)
      AS orders_not_loaded,
  (SELECT COUNT(*) FROM raw_laundry_orders_stg)
    - (SELECT COUNT(*) FROM order_items i
       JOIN orders o ON o.order_id = i.order_id
       WHERE o.source_order_code IS NOT NULL)
      AS order_items_not_loaded,
  (SELECT COUNT(*) FROM raw_laundry_orders_stg)
    - (SELECT COUNT(*) FROM payments p
       JOIN orders o ON o.source_order_code = p.reference)
      AS payments_not_loaded,
  (SELECT COUNT(*) FROM raw_laundry_orders_stg
   WHERE TRIM(pickupdate) IS NOT NULL)
    - (SELECT COUNT(*) FROM collections c
       JOIN orders o ON o.order_id = c.order_id
       WHERE o.source_order_code IS NOT NULL)
      AS collections_not_loaded
FROM dual;

SELECT
  (SELECT COUNT(*) FROM orders o
   LEFT JOIN customers c ON c.customer_id = o.customer_id
   WHERE c.customer_id IS NULL) AS orders_without_customer,
  (SELECT COUNT(*) FROM orders o
   LEFT JOIN branches b ON b.branch_id = o.branch_id
   WHERE o.branch_id IS NOT NULL AND b.branch_id IS NULL) AS orders_without_branch,
  (SELECT COUNT(*) FROM order_items i
   LEFT JOIN orders o ON o.order_id = i.order_id
   WHERE o.order_id IS NULL) AS items_without_order,
  (SELECT COUNT(*) FROM order_items i
   LEFT JOIN services s ON s.service_id = i.service_id
   WHERE s.service_id IS NULL) AS items_without_service,
  (SELECT COUNT(*) FROM payments p
   LEFT JOIN orders o ON o.order_id = p.order_id
   WHERE o.order_id IS NULL) AS payments_without_order,
  (SELECT COUNT(*) FROM collections c
   LEFT JOIN orders o ON o.order_id = c.order_id
   WHERE o.order_id IS NULL) AS collections_without_order
FROM dual;

SELECT 'ORDER_STATUS_HISTORY' AS child_table, COUNT(*) AS orphan_rows
FROM order_status_history h
LEFT JOIN orders o ON o.order_id = h.order_id
WHERE o.order_id IS NULL
UNION ALL
SELECT 'DAMAGE_CLAIMS', COUNT(*)
FROM damage_claims d
LEFT JOIN orders o ON o.order_id = d.order_id
WHERE o.order_id IS NULL
UNION ALL
SELECT 'ORDER_ARCHIVE_ITEMS', COUNT(*)
FROM order_archive_items i
LEFT JOIN order_archive a ON a.original_order_id = i.order_id
WHERE a.original_order_id IS NULL
UNION ALL
SELECT 'ORDER_ARCHIVE_PAYMENTS', COUNT(*)
FROM order_archive_payments p
LEFT JOIN order_archive a ON a.original_order_id = p.order_id
WHERE a.original_order_id IS NULL
UNION ALL
SELECT 'ORDER_ARCHIVE_COLLECTIONS', COUNT(*)
FROM order_archive_collections c
LEFT JOIN order_archive a ON a.original_order_id = c.order_id
WHERE a.original_order_id IS NULL
UNION ALL
SELECT 'ORDER_ARCHIVE_STATUS_HISTORY', COUNT(*)
FROM order_archive_status_history h
LEFT JOIN order_archive a ON a.original_order_id = h.order_id
WHERE a.original_order_id IS NULL
UNION ALL
SELECT 'ORDER_ARCHIVE_DAMAGE_CLAIMS', COUNT(*)
FROM order_archive_damage_claims d
LEFT JOIN order_archive a ON a.original_order_id = d.order_id
WHERE a.original_order_id IS NULL
ORDER BY 1;

SELECT constraint_name, constraint_type, table_name, status, validated
FROM user_constraints
WHERE table_name IN (
  'CUSTOMERS','BRANCHES','SERVICES','ORDERS','ORDER_ITEMS','PAYMENTS',
  'COLLECTIONS','ORDER_STATUS_HISTORY','DAMAGE_CLAIMS','ORDER_ARCHIVE',
  'ORDER_ARCHIVE_ITEMS','ORDER_ARCHIVE_PAYMENTS','ORDER_ARCHIVE_COLLECTIONS',
  'ORDER_ARCHIVE_STATUS_HISTORY','ORDER_ARCHIVE_DAMAGE_CLAIMS',
  'VW_BRANCH_READONLY'
)
ORDER BY table_name, constraint_type, constraint_name;

SELECT COUNT(*) AS table_constraints_not_enabled_or_validated
FROM user_constraints
WHERE table_name IN (
  'CUSTOMERS','BRANCHES','SERVICES','ORDERS','ORDER_ITEMS','PAYMENTS',
  'COLLECTIONS','ORDER_STATUS_HISTORY','DAMAGE_CLAIMS','ORDER_ARCHIVE',
  'ORDER_ARCHIVE_ITEMS','ORDER_ARCHIVE_PAYMENTS','ORDER_ARCHIVE_COLLECTIONS',
  'ORDER_ARCHIVE_STATUS_HISTORY','ORDER_ARCHIVE_DAMAGE_CLAIMS'
)
AND constraint_type IN ('C','P','R','U')
AND (status <> 'ENABLED' OR validated <> 'VALIDATED');

SELECT COUNT(*) AS unnamed_active_constraints
FROM user_constraints
WHERE table_name NOT LIKE 'BIN$%'
  AND generated = 'GENERATED NAME';

SELECT COUNT(*) AS missing_foreign_key_indexes
FROM user_constraints c
JOIN user_cons_columns cc
  ON cc.constraint_name = c.constraint_name
 AND cc.table_name = c.table_name
WHERE c.constraint_type = 'R'
  AND NOT EXISTS (
    SELECT 1 FROM user_ind_columns ic
    WHERE ic.table_name = cc.table_name
      AND ic.column_name = cc.column_name
      AND ic.column_position = cc.position
  );

SELECT COUNT(*) AS indexes_outside_phase_iii_index_tablespace
FROM user_indexes
WHERE table_name IN (
  'CUSTOMERS','BRANCHES','SERVICES','ORDERS','ORDER_ITEMS','PAYMENTS',
  'COLLECTIONS','ORDER_STATUS_HISTORY','DAMAGE_CLAIMS','ORDER_ARCHIVE',
  'ORDER_ARCHIVE_ITEMS','ORDER_ARCHIVE_PAYMENTS','ORDER_ARCHIVE_COLLECTIONS',
  'ORDER_ARCHIVE_STATUS_HISTORY','ORDER_ARCHIVE_DAMAGE_CLAIMS'
)
AND tablespace_name <> 'LAUNDRYTRACK_IDX';

SAVEPOINT lt_readonly_view_test;
BEGIN
  UPDATE vw_branch_readonly SET district = 'TEST' WHERE 1 = 0;
  RAISE_APPLICATION_ERROR(-20998, 'Read-only view accepted DML');
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE = -42399 THEN
      DBMS_OUTPUT.PUT_LINE('PASS read-only view: ' || SQLERRM);
      ROLLBACK TO lt_readonly_view_test;
    ELSE
      RAISE;
    END IF;
END;
/

SELECT COUNT(*) AS daily_summary_groups FROM vw_daily_summary;
