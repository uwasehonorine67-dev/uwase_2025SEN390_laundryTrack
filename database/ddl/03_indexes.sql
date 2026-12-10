
WHENEVER SQLERROR EXIT SQL.SQLCODE

ALTER INDEX ix_orders_customer RENAME TO idx_orders_customer_id;
ALTER INDEX ix_payments_order RENAME TO idx_payments_order_id;
DROP INDEX ix_order_items_order;

DECLARE
  v_index_name VARCHAR2(128);
  v_table_name VARCHAR2(30);
BEGIN
  FOR r IN (
    SELECT c.table_name, c.constraint_type, c.index_name,
           (SELECT MIN(ic.column_name) KEEP (DENSE_RANK FIRST
                    ORDER BY ic.column_position)
              FROM user_ind_columns ic
             WHERE ic.index_name = c.index_name) AS column_name
      FROM user_constraints c
     WHERE c.constraint_type IN ('P','U')
       AND c.index_name LIKE 'SYS_C%'
  ) LOOP
    v_table_name := LOWER(r.table_name);
    IF r.constraint_type = 'P' THEN
      v_index_name := 'idx_' || v_table_name || '_' || LOWER(r.column_name);
    ELSE
      v_index_name := 'uq_' || v_table_name || '_' || LOWER(r.column_name);
    END IF;

    EXECUTE IMMEDIATE
      'ALTER INDEX ' || DBMS_ASSERT.SIMPLE_SQL_NAME(r.index_name) ||
      ' RENAME TO ' || DBMS_ASSERT.SIMPLE_SQL_NAME(v_index_name);
    EXECUTE IMMEDIATE
      'ALTER INDEX ' || DBMS_ASSERT.SIMPLE_SQL_NAME(v_index_name) ||
      ' REBUILD TABLESPACE laundrytrack_idx';
  END LOOP;
END;
/

CREATE INDEX idx_orders_branch_order_date
  ON orders(branch_id, order_date) TABLESPACE laundrytrack_idx;
CREATE INDEX idx_orders_status_order_date
  ON orders(order_status, order_date) TABLESPACE laundrytrack_idx;
CREATE INDEX idx_order_items_service_id
  ON order_items(service_id) TABLESPACE laundrytrack_idx;
CREATE INDEX idx_order_items_order_service
  ON order_items(order_id, service_id) TABLESPACE laundrytrack_idx;
CREATE INDEX idx_order_status_history_order_id
  ON order_status_history(order_id) TABLESPACE laundrytrack_idx;
CREATE INDEX idx_damage_claims_order_id
  ON damage_claims(order_id) TABLESPACE laundrytrack_idx;
CREATE INDEX idx_order_archive_customer_id
  ON order_archive(customer_id) TABLESPACE laundrytrack_idx;
CREATE INDEX idx_order_archive_items_order_id
  ON order_archive_items(order_id) TABLESPACE laundrytrack_idx;
CREATE INDEX idx_order_archive_payments_order_id
  ON order_archive_payments(order_id) TABLESPACE laundrytrack_idx;
CREATE INDEX idx_order_archive_collections_order_id
  ON order_archive_collections(order_id) TABLESPACE laundrytrack_idx;
CREATE INDEX idx_order_archive_status_history_order_id
  ON order_archive_status_history(order_id) TABLESPACE laundrytrack_idx;
CREATE INDEX idx_order_archive_damage_claims_order_id
  ON order_archive_damage_claims(order_id) TABLESPACE laundrytrack_idx;

CREATE UNIQUE INDEX uq_branches_name_upper
  ON branches(UPPER(branch_name)) TABLESPACE laundrytrack_idx;
