-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Phase VI: compound trigger audits one Orders statement and counts affected rows.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE TRIGGER trg_p6_orders_compound
FOR INSERT OR UPDATE OR DELETE ON orders
COMPOUND TRIGGER
  g_audit_id NUMBER;
  g_affected_rows PLS_INTEGER := 0;
  g_operation VARCHAR2(6);

  BEFORE STATEMENT IS
  BEGIN
    IF INSERTING THEN
      g_operation := 'INSERT';
    ELSIF UPDATING THEN
      g_operation := 'UPDATE';
    ELSE
      g_operation := 'DELETE';
    END IF;

    g_audit_id := phase6_policy_pkg.begin_dml('ORDERS', g_operation);
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
  BEGIN
    g_affected_rows := g_affected_rows + 1;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    phase6_audit_pkg.set_affected_rows(g_audit_id, g_affected_rows);
  END AFTER STATEMENT;
END trg_p6_orders_compound;
/
