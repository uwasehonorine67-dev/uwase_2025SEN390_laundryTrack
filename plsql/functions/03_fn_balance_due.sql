-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Return an order's remaining balance, never a negative amount.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE FUNCTION fn_balance_due (
  p_order_id IN orders.order_id%TYPE
) RETURN NUMBER
IS
  l_order_exists NUMBER;
  l_balance NUMBER;
  e_null_order_id EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_null_order_id, -20105);
BEGIN
  IF p_order_id IS NULL THEN
    RAISE e_null_order_id;
  END IF;

  SELECT 1
    INTO l_order_exists
    FROM dual
   WHERE EXISTS (
           SELECT 1 FROM orders o WHERE o.order_id = p_order_id
         )
      OR EXISTS (
           SELECT 1
             FROM order_archive a
            WHERE a.original_order_id = p_order_id
         );

  l_balance := GREATEST(
    fn_order_total(p_order_id) - fn_paid_total(p_order_id),
    0
  );

  RETURN l_balance;
EXCEPTION
  WHEN e_null_order_id THEN
    RAISE_APPLICATION_ERROR(-20105, 'An order ID is required.');
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20106, 'The requested order does not exist.');
END;
/
SHOW ERRORS FUNCTION fn_balance_due
