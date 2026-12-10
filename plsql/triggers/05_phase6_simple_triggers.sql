-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Phase VI: before-statement policy and audit logging on existing tables.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE TRIGGER trg_p6_branches_dml
BEFORE INSERT OR UPDATE OR DELETE ON branches
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('BRANCHES', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('BRANCHES', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('BRANCHES', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_collections_dml
BEFORE INSERT OR UPDATE OR DELETE ON collections
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('COLLECTIONS', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('COLLECTIONS', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('COLLECTIONS', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_customers_dml
BEFORE INSERT OR UPDATE OR DELETE ON customers
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('CUSTOMERS', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('CUSTOMERS', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('CUSTOMERS', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_damage_claims_dml
BEFORE INSERT OR UPDATE OR DELETE ON damage_claims
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('DAMAGE_CLAIMS', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('DAMAGE_CLAIMS', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('DAMAGE_CLAIMS', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_order_archive_dml
BEFORE INSERT OR UPDATE OR DELETE ON order_archive
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_arc_collections_dml
BEFORE INSERT OR UPDATE OR DELETE ON order_archive_collections
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_COLLECTIONS', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_COLLECTIONS', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_COLLECTIONS', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_arc_claims_dml
BEFORE INSERT OR UPDATE OR DELETE ON order_archive_damage_claims
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_DAMAGE_CLAIMS', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_DAMAGE_CLAIMS', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_DAMAGE_CLAIMS', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_arc_items_dml
BEFORE INSERT OR UPDATE OR DELETE ON order_archive_items
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_ITEMS', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_ITEMS', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_ITEMS', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_arc_payments_dml
BEFORE INSERT OR UPDATE OR DELETE ON order_archive_payments
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_PAYMENTS', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_PAYMENTS', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_PAYMENTS', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_arc_status_dml
BEFORE INSERT OR UPDATE OR DELETE ON order_archive_status_history
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_STATUS_HISTORY', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_STATUS_HISTORY', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ARCHIVE_STATUS_HISTORY', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_order_items_dml
BEFORE INSERT OR UPDATE OR DELETE ON order_items
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ITEMS', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ITEMS', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_ITEMS', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_order_history_dml
BEFORE INSERT OR UPDATE OR DELETE ON order_status_history
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_STATUS_HISTORY', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_STATUS_HISTORY', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('ORDER_STATUS_HISTORY', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_payments_dml
BEFORE INSERT OR UPDATE OR DELETE ON payments
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('PAYMENTS', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('PAYMENTS', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('PAYMENTS', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_raw_staging_dml
BEFORE INSERT OR UPDATE OR DELETE ON raw_laundry_orders_stg
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('RAW_LAUNDRY_ORDERS_STG', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('RAW_LAUNDRY_ORDERS_STG', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('RAW_LAUNDRY_ORDERS_STG', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_services_dml
BEFORE INSERT OR UPDATE OR DELETE ON services
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('SERVICES', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('SERVICES', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('SERVICES', 'DELETE');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_p6_holidays_dml
BEFORE INSERT OR UPDATE OR DELETE ON holidays
DECLARE
  l_audit_id NUMBER;
BEGIN
  IF INSERTING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('HOLIDAYS', 'INSERT');
  ELSIF UPDATING THEN
    l_audit_id := phase6_policy_pkg.begin_dml('HOLIDAYS', 'UPDATE');
  ELSE
    l_audit_id := phase6_policy_pkg.begin_dml('HOLIDAYS', 'DELETE');
  END IF;
END;
/
