
-- Run once with plan_phase=BEFORE, add indexes, then rerun with AFTER.
-- In SQL*Plus: DEFINE plan_phase = BEFORE (then later DEFINE plan_phase = AFTER)
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

EXPLAIN PLAN SET STATEMENT_ID = 'LT_&plan_phase' FOR
SELECT /*+ INDEX(o idx_orders_branch_order_date) */
       o.order_id, o.source_order_code, o.order_date, o.order_status
FROM orders o
WHERE o.branch_id = (
        SELECT b.branch_id FROM branches b WHERE b.branch_name = 'Remera Hub'
      )
  AND o.order_date >= TIMESTAMP '2026-01-01 00:00:00'
  AND o.order_date < TIMESTAMP '2027-01-01 00:00:00';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(
  NULL, 'LT_&plan_phase', 'BASIC +PREDICATE'));
