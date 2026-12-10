-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Collect only a ready, fully paid order and return its handover timestamp.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE PROCEDURE pr_collect_order (
  p_order_id IN orders.order_id%TYPE,
  p_collected_by IN collections.collected_by%TYPE DEFAULT USER,
  p_collected_at OUT collections.collected_at%TYPE
)
IS
  l_status orders.order_status%TYPE;
  l_balance NUMBER;
  e_duplicate_collection EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_duplicate_collection, -1);
BEGIN
  SAVEPOINT p5_collect_order_start;
  p_collected_at := NULL;

  IF p_order_id IS NULL THEN
    RAISE_APPLICATION_ERROR(-20140, 'An order ID is required.');
  END IF;

  SELECT order_status
    INTO l_status
    FROM orders
   WHERE order_id = p_order_id
   FOR UPDATE;

  IF l_status <> 'READY' THEN
    RAISE_APPLICATION_ERROR(-20141, 'Only READY orders may be collected.');
  END IF;

  l_balance := fn_balance_due(p_order_id);
  IF l_balance > 0 THEN
    RAISE_APPLICATION_ERROR(-20142, 'The order must be fully paid before collection.');
  END IF;

  INSERT INTO collections (order_id, collected_by)
  VALUES (p_order_id, p_collected_by)
  RETURNING collected_at INTO p_collected_at;

  UPDATE orders
     SET order_status = 'COLLECTED'
   WHERE order_id = p_order_id;
EXCEPTION
  WHEN e_duplicate_collection THEN
    ROLLBACK TO p5_collect_order_start;
    RAISE_APPLICATION_ERROR(-20143, 'A collection has already been recorded for this order.');
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO p5_collect_order_start;
    RAISE_APPLICATION_ERROR(-20144, 'The requested order does not exist.');
  WHEN OTHERS THEN
    ROLLBACK TO p5_collect_order_start;
    RAISE;
END;
/
SHOW ERRORS PROCEDURE pr_collect_order
