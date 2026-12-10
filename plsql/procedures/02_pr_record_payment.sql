-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Record a valid payment and return the remaining order balance.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE PROCEDURE pr_record_payment (
  p_order_id IN orders.order_id%TYPE,
  p_amount IN payments.amount%TYPE,
  p_method IN payments.payment_method%TYPE,
  p_reference IN payments.reference%TYPE DEFAULT NULL,
  p_balance_after OUT NUMBER
)
IS
  l_order_id orders.order_id%TYPE;
  l_balance NUMBER;
  e_check_violation EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_violation, -2290);
  e_foreign_key_violation EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_foreign_key_violation, -2291);
BEGIN
  SAVEPOINT p5_record_payment_start;
  p_balance_after := NULL;

  IF p_order_id IS NULL THEN
    RAISE_APPLICATION_ERROR(-20120, 'An order ID is required.');
  END IF;
  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE_APPLICATION_ERROR(-20121, 'Payment amount must be greater than zero.');
  END IF;
  IF p_method IS NULL THEN
    RAISE_APPLICATION_ERROR(-20122, 'Select a payment method.');
  END IF;

  SELECT order_id
    INTO l_order_id
    FROM orders
   WHERE order_id = p_order_id
   FOR UPDATE;

  l_balance := fn_balance_due(l_order_id);
  IF p_amount > l_balance THEN
    RAISE_APPLICATION_ERROR(-20123, 'Payment exceeds the outstanding balance.');
  END IF;

  INSERT INTO payments (order_id, amount, payment_method, reference)
  VALUES (l_order_id, p_amount, UPPER(TRIM(p_method)), p_reference);

  p_balance_after := fn_balance_due(l_order_id);
EXCEPTION
  WHEN e_check_violation THEN
    ROLLBACK TO p5_record_payment_start;
    RAISE_APPLICATION_ERROR(-20124, 'Payment method is not allowed by the database rules.');
  WHEN e_foreign_key_violation THEN
    ROLLBACK TO p5_record_payment_start;
    RAISE_APPLICATION_ERROR(-20125, 'The requested order does not exist.');
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO p5_record_payment_start;
    RAISE_APPLICATION_ERROR(-20125, 'The requested order does not exist.');
  WHEN OTHERS THEN
    ROLLBACK TO p5_record_payment_start;
    RAISE;
END;
/
SHOW ERRORS PROCEDURE pr_record_payment
