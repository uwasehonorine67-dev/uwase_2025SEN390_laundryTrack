-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Exercise Phase V calculation functions against existing project data.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON

DECLARE
  l_order_id orders.order_id%TYPE;
  l_customer_id customers.customer_id%TYPE;
  l_expected NUMBER;
  l_actual NUMBER;

  PROCEDURE assert_close (
    p_label IN VARCHAR2,
    p_expected IN NUMBER,
    p_actual IN NUMBER
  )
  IS
  BEGIN
    IF ABS(p_expected - p_actual) > 0.001 THEN
      RAISE_APPLICATION_ERROR(
        -20200,
        p_label || ' expected ' || p_expected || ', got ' || p_actual
      );
    END IF;
    DBMS_OUTPUT.PUT_LINE(
      'PASS ' || p_label || ': expected=' || p_expected || ', actual=' || p_actual
    );
  END assert_close;
BEGIN
  SELECT MIN(order_id)
    INTO l_order_id
    FROM orders;
  IF l_order_id IS NULL THEN
    RAISE_APPLICATION_ERROR(-20201, 'Function tests require at least one order.');
  END IF;

  SELECT customer_id
    INTO l_customer_id
    FROM orders
   WHERE order_id = l_order_id;

  SELECT NVL(SUM(quantity * unit_price_snapshot), 0)
    INTO l_expected
    FROM order_items
   WHERE order_id = l_order_id;
  l_actual := fn_order_total(l_order_id);
  assert_close('FN_ORDER_TOTAL', l_expected, l_actual);

  SELECT NVL(SUM(amount), 0)
    INTO l_expected
    FROM payments
   WHERE order_id = l_order_id;
  l_actual := fn_paid_total(l_order_id);
  assert_close('FN_PAID_TOTAL', l_expected, l_actual);

  l_actual := fn_balance_due(l_order_id);
  assert_close('FN_BALANCE_DUE', GREATEST(
    fn_order_total(l_order_id) - fn_paid_total(l_order_id), 0
  ), l_actual);

  SELECT NVL(SUM(all_payments.amount), 0)
    INTO l_expected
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
  l_actual := fn_customer_lifetime_value(l_customer_id);
  assert_close('FN_CUSTOMER_LIFETIME_VALUE', l_expected, l_actual);

  BEGIN
    l_actual := fn_order_total(NULL);
    RAISE_APPLICATION_ERROR(-20202, 'FN_ORDER_TOTAL accepted a NULL ID.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20101 THEN
        DBMS_OUTPUT.PUT_LINE('PASS FN_ORDER_TOTAL rejects NULL: ' || SQLERRM);
      ELSE
        RAISE;
      END IF;
  END;

  BEGIN
    l_actual := fn_paid_total(-999999999);
    RAISE_APPLICATION_ERROR(-20203, 'FN_PAID_TOTAL accepted an unknown order.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20104 THEN
        DBMS_OUTPUT.PUT_LINE('PASS FN_PAID_TOTAL rejects missing order: ' || SQLERRM);
      ELSE
        RAISE;
      END IF;
  END;

  BEGIN
    l_actual := fn_balance_due(NULL);
    RAISE_APPLICATION_ERROR(-20204, 'FN_BALANCE_DUE accepted a NULL ID.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20105 THEN
        DBMS_OUTPUT.PUT_LINE('PASS FN_BALANCE_DUE rejects NULL: ' || SQLERRM);
      ELSE
        RAISE;
      END IF;
  END;

  BEGIN
    l_actual := fn_customer_lifetime_value(-999999999);
    RAISE_APPLICATION_ERROR(-20205, 'FN_CUSTOMER_LIFETIME_VALUE accepted an unknown customer.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20108 THEN
        DBMS_OUTPUT.PUT_LINE(
          'PASS FN_CUSTOMER_LIFETIME_VALUE rejects missing customer: ' || SQLERRM
        );
      ELSE
        RAISE;
      END IF;
  END;
END;
/
