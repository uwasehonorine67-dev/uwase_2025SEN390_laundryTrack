
WHENEVER SQLERROR EXIT SQL.SQLCODE

DECLARE
  PROCEDURE rename_generated_constraints IS
    v_name VARCHAR2(128);
    v_table VARCHAR2(30);
    v_column VARCHAR2(30);
    v_parent VARCHAR2(30);
    v_old VARCHAR2(128);
  BEGIN
    FOR r IN (
      SELECT c.table_name,
             c.constraint_name,
             c.constraint_type,
             c.search_condition_vc,
             (SELECT MIN(cc.column_name)
                FROM user_cons_columns cc
               WHERE cc.constraint_name = c.constraint_name) AS column_name,
             (SELECT p.table_name
                FROM user_constraints p
               WHERE p.constraint_name = c.r_constraint_name) AS parent_table
        FROM user_constraints c
       WHERE c.generated = 'GENERATED NAME'
         AND c.table_name IN (
           'CUSTOMERS','SERVICES','ORDERS','ORDER_ITEMS','PAYMENTS',
           'COLLECTIONS','ORDER_STATUS_HISTORY','DAMAGE_CLAIMS','ORDER_ARCHIVE',
           'ORDER_ARCHIVE_ITEMS','ORDER_ARCHIVE_PAYMENTS',
           'ORDER_ARCHIVE_COLLECTIONS','ORDER_ARCHIVE_STATUS_HISTORY',
           'ORDER_ARCHIVE_DAMAGE_CLAIMS','BRANCHES'
         )
    ) LOOP
      v_table := LOWER(r.table_name);
      v_column := LOWER(NVL(r.column_name, 'rule'));
      v_parent := LOWER(NVL(r.parent_table, 'parent'));

      IF r.constraint_type = 'P' THEN
        v_name := 'pk_' || v_table;
      ELSIF r.constraint_type = 'U' THEN
        v_name := 'uq_' || v_table || '_' || v_column;
      ELSIF r.constraint_type = 'R' THEN
        v_name := 'fk_' || v_table || '_' || v_parent;
      ELSIF r.constraint_type = 'C'
        AND UPPER(r.search_condition_vc) LIKE '%IS NOT NULL%' THEN
        v_name := 'nn_' || v_table || '_' || v_column;
        IF v_table = 'order_status_history' THEN
          v_name := REPLACE(v_name, 'order_status_history', 'osh');
        ELSIF v_table = 'damage_claims' THEN
          v_name := REPLACE(v_name, 'damage_claims', 'claims');
        END IF;
        v_name := REPLACE(v_name, 'order_archive_damage_claims', 'oadc');
        v_name := REPLACE(v_name, 'order_archive_status_history', 'oash');
        v_name := REPLACE(v_name, 'order_archive_collections', 'oac');
        v_name := REPLACE(v_name, 'order_archive_payments', 'oap');
        v_name := REPLACE(v_name, 'order_archive_items', 'oai');
        v_name := REPLACE(v_name, 'compensation_amount', 'comp_amount');
        v_name := REPLACE(v_name, 'original_order_id', 'orig_order_id');
        v_name := SUBSTR(v_name, 1, 30);
      ELSIF r.constraint_type = 'C' THEN
        v_name := 'ck_' || v_table || '_' || v_column;
      ELSE
        CONTINUE;
      END IF;

      SELECT c.constraint_name
        INTO v_old
        FROM user_constraints c
       WHERE c.constraint_name = r.constraint_name;

      EXECUTE IMMEDIATE
        'ALTER TABLE ' || DBMS_ASSERT.SIMPLE_SQL_NAME(r.table_name) ||
        ' RENAME CONSTRAINT ' || DBMS_ASSERT.SIMPLE_SQL_NAME(v_old) ||
        ' TO ' || DBMS_ASSERT.SIMPLE_SQL_NAME(v_name);
    END LOOP;
  END rename_generated_constraints;
BEGIN
  rename_generated_constraints;
END;
/

CREATE UNIQUE INDEX idx_customers_customer_code
  ON customers(customer_code) TABLESPACE laundrytrack_idx;
CREATE UNIQUE INDEX idx_orders_source_order_code
  ON orders(source_order_code) TABLESPACE laundrytrack_idx;
CREATE UNIQUE INDEX idx_branches_branch_id
  ON branches(branch_id) TABLESPACE laundrytrack_idx;
CREATE UNIQUE INDEX idx_branches_branch_name
  ON branches(branch_name) TABLESPACE laundrytrack_idx;
CREATE UNIQUE INDEX idx_order_archive_original_order_id
  ON order_archive(original_order_id) TABLESPACE laundrytrack_idx;
CREATE UNIQUE INDEX idx_order_archive_items_order_item_id
  ON order_archive_items(order_item_id) TABLESPACE laundrytrack_idx;
CREATE UNIQUE INDEX idx_order_archive_payments_payment_id
  ON order_archive_payments(payment_id) TABLESPACE laundrytrack_idx;
CREATE UNIQUE INDEX idx_order_archive_collections_collection_id
  ON order_archive_collections(collection_id) TABLESPACE laundrytrack_idx;
CREATE UNIQUE INDEX idx_order_archive_status_history_history_id
  ON order_archive_status_history(history_id) TABLESPACE laundrytrack_idx;
CREATE UNIQUE INDEX idx_order_archive_damage_claims_claim_id
  ON order_archive_damage_claims(claim_id) TABLESPACE laundrytrack_idx;

ALTER TABLE customers ADD CONSTRAINT uq_customers_customer_code
  UNIQUE (customer_code) USING INDEX idx_customers_customer_code ENABLE VALIDATE;
ALTER TABLE orders ADD CONSTRAINT uq_orders_source_order_code
  UNIQUE (source_order_code) USING INDEX idx_orders_source_order_code ENABLE VALIDATE;

ALTER TABLE branches MODIFY (
  branch_name CONSTRAINT nn_branches_branch_name NOT NULL,
  district CONSTRAINT nn_branches_district NOT NULL
);
ALTER TABLE branches ADD CONSTRAINT pk_branches
  PRIMARY KEY (branch_id) USING INDEX idx_branches_branch_id ENABLE VALIDATE;
ALTER TABLE branches ADD CONSTRAINT uq_branches_branch_name
  UNIQUE (branch_name) USING INDEX idx_branches_branch_name ENABLE VALIDATE;

ALTER TABLE orders ADD CONSTRAINT fk_orders_branches
  FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
  ON DELETE SET NULL ENABLE VALIDATE;
ALTER TABLE orders ADD CONSTRAINT ck_orders_customer_type
  CHECK (customer_type IN ('WALK-IN','REGULAR','CORPORATE','VIP','UNKNOWN'))
  ENABLE VALIDATE;
ALTER TABLE orders ADD CONSTRAINT ck_orders_pickup_date
  CHECK (pickup_date IS NULL OR pickup_date >= TRUNC(order_date))
  ENABLE VALIDATE;
ALTER TABLE orders ADD CONSTRAINT ck_orders_total_expense
  CHECK (total_expense >= 0) ENABLE VALIDATE;
ALTER TABLE order_archive ADD CONSTRAINT uq_order_archive_original_order_id
  UNIQUE (original_order_id)
  USING INDEX idx_order_archive_original_order_id ENABLE VALIDATE;
ALTER TABLE order_archive ADD CONSTRAINT ck_order_archive_total_expense
  CHECK (total_expense >= 0) ENABLE VALIDATE;
ALTER TABLE order_archive ADD CONSTRAINT ck_order_archive_order_status
  CHECK (order_status IN
    ('RECEIVED','IN_PROGRESS','READY','UNPAID','COLLECTED','CANCELLED'))
  ENABLE VALIDATE;
ALTER TABLE order_archive ADD CONSTRAINT ck_order_archive_customer_type
  CHECK (customer_type IN ('WALK-IN','REGULAR','CORPORATE','VIP','UNKNOWN'))
  ENABLE VALIDATE;
ALTER TABLE order_archive ADD CONSTRAINT ck_order_archive_pickup_date
  CHECK (pickup_date IS NULL OR pickup_date >= TRUNC(order_date))
  ENABLE VALIDATE;

ALTER TABLE payments DROP CONSTRAINT ck_payments_payment_method;
ALTER TABLE payments ADD CONSTRAINT ck_payments_payment_method
  CHECK (payment_method IN ('CASH','MOBILE_MONEY','CARD','BANK','UNKNOWN'))
  ENABLE VALIDATE;

ALTER TABLE order_items DROP CONSTRAINT fk_order_items_orders;
ALTER TABLE order_items ADD CONSTRAINT fk_order_items_orders
  FOREIGN KEY (order_id) REFERENCES orders(order_id)
  ENABLE VALIDATE;

ALTER TABLE order_archive_items ADD CONSTRAINT pk_order_archive_items
  PRIMARY KEY (order_item_id) USING INDEX idx_order_archive_items_order_item_id ENABLE VALIDATE;
ALTER TABLE order_archive_items ADD CONSTRAINT fk_order_archive_items_order_archive
  FOREIGN KEY (order_id) REFERENCES order_archive(original_order_id)
  ON DELETE CASCADE ENABLE VALIDATE;

ALTER TABLE order_archive_payments ADD CONSTRAINT pk_order_archive_payments
  PRIMARY KEY (payment_id) USING INDEX idx_order_archive_payments_payment_id ENABLE VALIDATE;
ALTER TABLE order_archive_payments ADD CONSTRAINT fk_order_archive_payments_order_archive
  FOREIGN KEY (order_id) REFERENCES order_archive(original_order_id)
  ON DELETE CASCADE ENABLE VALIDATE;

ALTER TABLE order_archive_collections ADD CONSTRAINT pk_order_archive_collections
  PRIMARY KEY (collection_id) USING INDEX idx_order_archive_collections_collection_id ENABLE VALIDATE;
ALTER TABLE order_archive_collections ADD CONSTRAINT fk_order_archive_collections_order_archive
  FOREIGN KEY (order_id) REFERENCES order_archive(original_order_id)
  ON DELETE CASCADE ENABLE VALIDATE;

ALTER TABLE order_archive_status_history ADD CONSTRAINT pk_order_archive_status_history
  PRIMARY KEY (history_id) USING INDEX idx_order_archive_status_history_history_id ENABLE VALIDATE;
ALTER TABLE order_archive_status_history ADD CONSTRAINT fk_order_archive_status_history_order_archive
  FOREIGN KEY (order_id) REFERENCES order_archive(original_order_id)
  ON DELETE CASCADE ENABLE VALIDATE;

ALTER TABLE order_archive_damage_claims ADD CONSTRAINT pk_order_archive_damage_claims
  PRIMARY KEY (claim_id) USING INDEX idx_order_archive_damage_claims_claim_id ENABLE VALIDATE;
ALTER TABLE order_archive_damage_claims ADD CONSTRAINT fk_order_archive_damage_claims_order_archive
  FOREIGN KEY (order_id) REFERENCES order_archive(original_order_id)
  ON DELETE CASCADE ENABLE VALIDATE;

ALTER TABLE order_archive_items ADD CONSTRAINT ck_order_archive_items_quantity
  CHECK (quantity > 0) ENABLE VALIDATE;
ALTER TABLE order_archive_items ADD CONSTRAINT ck_order_archive_items_unit_price_snapshot
  CHECK (unit_price_snapshot >= 0) ENABLE VALIDATE;
ALTER TABLE order_archive_payments ADD CONSTRAINT ck_order_archive_payments_amount
  CHECK (amount > 0) ENABLE VALIDATE;
ALTER TABLE order_archive_payments ADD CONSTRAINT ck_order_archive_payments_payment_method
  CHECK (payment_method IN ('CASH','MOBILE_MONEY','CARD','BANK','UNKNOWN'))
  ENABLE VALIDATE;
ALTER TABLE order_archive_damage_claims ADD CONSTRAINT ck_order_archive_damage_claims_compensation_amount
  CHECK (compensation_amount >= 0) ENABLE VALIDATE;
ALTER TABLE order_archive_damage_claims ADD CONSTRAINT ck_order_archive_damage_claims_claim_status
  CHECK (claim_status IN ('OPEN','RESOLVED','REJECTED')) ENABLE VALIDATE;
