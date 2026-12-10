-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Normalize and update an order status; the existing trigger writes history.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE PROCEDURE pr_set_order_status (
  p_order_id IN orders.order_id%TYPE,
  p_new_status IN OUT orders.order_status%TYPE
)
IS
  l_current_status orders.order_status%TYPE;
  e_check_violation EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_violation, -2290);
BEGIN
  SAVEPOINT p5_set_status_start;

  IF p_order_id IS NULL THEN
    RAISE_APPLICATION_ERROR(-20130, 'An order ID is required.');
  END IF;
  IF p_new_status IS NULL OR TRIM(p_new_status) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20131, 'A new order status is required.');
  END IF;

  p_new_status := UPPER(TRIM(p_new_status));

  SELECT order_status
    INTO l_current_status
    FROM orders
   WHERE order_id = p_order_id
   FOR UPDATE;

  IF l_current_status <> p_new_status THEN
    UPDATE orders
       SET order_status = p_new_status
     WHERE order_id = p_order_id;
  END IF;
EXCEPTION
  WHEN e_check_violation THEN
    ROLLBACK TO p5_set_status_start;
    RAISE_APPLICATION_ERROR(-20132, 'The requested status is not allowed.');
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO p5_set_status_start;
    RAISE_APPLICATION_ERROR(-20133, 'The requested order does not exist.');
  WHEN OTHERS THEN
    ROLLBACK TO p5_set_status_start;
    RAISE;
END;
/
SHOW ERRORS PROCEDURE pr_set_order_status
