-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Calculate the total payments received for one customer's orders.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE FUNCTION fn_customer_lifetime_value (
  p_customer_id IN customers.customer_id%TYPE
) RETURN NUMBER
IS
  l_customer_id customers.customer_id%TYPE;
  l_total NUMBER;
  e_null_customer_id EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_null_customer_id, -20107);
BEGIN
  IF p_customer_id IS NULL THEN
    RAISE e_null_customer_id;
  END IF;

  SELECT customer_id
    INTO l_customer_id
    FROM customers
   WHERE customer_id = p_customer_id;

  SELECT NVL(SUM(all_payments.amount), 0)
    INTO l_total
    FROM (
      SELECT p.amount
        FROM orders o
        JOIN payments p ON p.order_id = o.order_id
       WHERE o.customer_id = l_customer_id
      UNION ALL
      SELECT ap.amount
        FROM order_archive a
        JOIN order_archive_payments ap
          ON ap.order_id = a.original_order_id
       WHERE a.customer_id = l_customer_id
    ) all_payments;

  RETURN l_total;
EXCEPTION
  WHEN e_null_customer_id THEN
    RAISE_APPLICATION_ERROR(-20107, 'A customer ID is required.');
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20108, 'The requested customer does not exist.');
END;
/
SHOW ERRORS FUNCTION fn_customer_lifetime_value
