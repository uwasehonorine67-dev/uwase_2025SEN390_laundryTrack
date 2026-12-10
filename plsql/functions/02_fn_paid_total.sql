-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Calculate the sum of payment events recorded for one order.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE FUNCTION fn_paid_total (
  p_order_id IN orders.order_id%TYPE
) RETURN NUMBER
IS
  l_order_id orders.order_id%TYPE;
  l_total NUMBER;
  e_null_order_id EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_null_order_id, -20103);
BEGIN
  IF p_order_id IS NULL THEN
    RAISE e_null_order_id;
  END IF;

  BEGIN
    SELECT order_id
      INTO l_order_id
      FROM orders
     WHERE order_id = p_order_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      SELECT original_order_id
        INTO l_order_id
        FROM order_archive
       WHERE original_order_id = p_order_id;
  END;

  SELECT NVL(SUM(payment_amount), 0)
    INTO l_total
    FROM (
      SELECT amount AS payment_amount
        FROM payments
       WHERE order_id = l_order_id
      UNION ALL
      SELECT amount
        FROM order_archive_payments
       WHERE order_id = l_order_id
    );

  RETURN l_total;
EXCEPTION
  WHEN e_null_order_id THEN
    RAISE_APPLICATION_ERROR(-20103, 'An order ID is required.');
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20104, 'The requested order does not exist.');
END;
/
SHOW ERRORS FUNCTION fn_paid_total
