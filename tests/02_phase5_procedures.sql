-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Exercise workflow procedures and verify rollback of partial order creation.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON

DECLARE
  l_customer_id customers.customer_id%TYPE;
  l_service_id services.service_id%TYPE;
  l_price services.current_price%TYPE;
  l_order_id orders.order_id%TYPE;
  l_failed_order_id orders.order_id%TYPE;
  l_status orders.order_status%TYPE;
  l_balance NUMBER;
  l_collected_at collections.collected_at%TYPE;
  l_count PLS_INTEGER;
  l_amount NUMBER;

  PROCEDURE assert_true (p_label IN VARCHAR2, p_condition IN BOOLEAN)
  IS
  BEGIN
    IF p_condition IS NULL OR NOT p_condition THEN
      RAISE_APPLICATION_ERROR(-20210, 'FAIL ' || p_label);
    END IF;
    DBMS_OUTPUT.PUT_LINE('PASS ' || p_label);
  END assert_true;
BEGIN
  SAVEPOINT p5_procedure_tests_start;

  INSERT INTO customers (customer_code, full_name)
  VALUES ('P5T' || SUBSTR(RAWTOHEX(SYS_GUID()), 1, 24), 'Phase V Test Customer')
  RETURNING customer_id INTO l_customer_id;

  SELECT service_id, current_price
    INTO l_service_id, l_price
    FROM services
   WHERE active = 'Y'
     AND current_price >= 2
     AND ROWNUM = 1;

  pr_create_order(
    p_customer_id => l_customer_id,
    p_service_id => l_service_id,
    p_quantity => 1,
    p_due_date => TRUNC(SYSDATE) + 1,
    p_notes => 'Phase V procedure test',
    p_order_id => l_order_id
  );
  assert_true('PR_CREATE_ORDER creates an order', l_order_id IS NOT NULL);
  SELECT COUNT(*) INTO l_count FROM order_items WHERE order_id = l_order_id;
  assert_true('PR_CREATE_ORDER creates its first item', l_count = 1);
  SELECT unit_price_snapshot INTO l_balance
    FROM order_items
   WHERE order_id = l_order_id;
  assert_true('PR_CREATE_ORDER snapshots current service price', l_balance = l_price);
  DBMS_OUTPUT.PUT_LINE(
    'PASS PR_CREATE_ORDER result: order_id=' || l_order_id || ', item_count=' || l_count
  );

  BEGIN
    pr_create_order(
      p_customer_id => l_customer_id,
      p_service_id => l_service_id,
      p_quantity => 0,
      p_due_date => NULL,
      p_notes => NULL,
      p_order_id => l_failed_order_id
    );
    RAISE_APPLICATION_ERROR(-20211, 'PR_CREATE_ORDER accepted zero quantity.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20112 THEN
        DBMS_OUTPUT.PUT_LINE('PASS PR_CREATE_ORDER rejects zero quantity: ' || SQLERRM);
      ELSE
        RAISE;
      END IF;
  END;

  BEGIN
    pr_create_order(
      p_customer_id => l_customer_id,
      p_service_id => -999999999,
      p_quantity => 1,
      p_due_date => NULL,
      p_notes => 'This must roll back',
      p_order_id => l_failed_order_id
    );
    RAISE_APPLICATION_ERROR(-20212, 'PR_CREATE_ORDER accepted a missing service.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20116 THEN
        SELECT COUNT(*) INTO l_count
          FROM orders
         WHERE order_id = l_failed_order_id;
        assert_true('PR_CREATE_ORDER rolls back its inserted header', l_count = 0);
        DBMS_OUTPUT.PUT_LINE('PASS PR_CREATE_ORDER invalid service: ' || SQLERRM);
      ELSE
        RAISE;
      END IF;
  END;

  l_amount := ROUND(l_price / 2, 2);
  pr_record_payment(
    p_order_id => l_order_id,
    p_amount => l_amount,
    p_method => 'CASH',
    p_reference => 'P5-' || SUBSTR(RAWTOHEX(SYS_GUID()), 1, 20),
    p_balance_after => l_balance
  );
  assert_true('PR_RECORD_PAYMENT returns updated balance', l_balance = l_price - l_amount);
  DBMS_OUTPUT.PUT_LINE(
    'PASS PR_RECORD_PAYMENT result: amount=' || l_amount || ', balance=' || l_balance
  );

  BEGIN
    pr_record_payment(
      p_order_id => l_order_id,
      p_amount => l_balance + 1,
      p_method => 'CASH',
      p_reference => NULL,
      p_balance_after => l_balance
    );
    RAISE_APPLICATION_ERROR(-20213, 'PR_RECORD_PAYMENT accepted an overpayment.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20123 THEN
        DBMS_OUTPUT.PUT_LINE('PASS PR_RECORD_PAYMENT rejects overpayment: ' || SQLERRM);
        l_balance := fn_balance_due(l_order_id);
      ELSE
        RAISE;
      END IF;
  END;

  BEGIN
    pr_record_payment(
      p_order_id => l_order_id,
      p_amount => 1,
      p_method => 'ONLINE',
      p_reference => NULL,
      p_balance_after => l_balance
    );
    RAISE_APPLICATION_ERROR(-20214, 'PR_RECORD_PAYMENT accepted an invalid method.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20124 THEN
        DBMS_OUTPUT.PUT_LINE('PASS PR_RECORD_PAYMENT rejects invalid method: ' || SQLERRM);
        l_balance := fn_balance_due(l_order_id);
      ELSE
        RAISE;
      END IF;
  END;

  pr_record_payment(
    p_order_id => l_order_id,
    p_amount => l_balance,
    p_method => 'MOBILE_MONEY',
    p_reference => 'P5-' || SUBSTR(RAWTOHEX(SYS_GUID()), 1, 20),
    p_balance_after => l_balance
  );
  assert_true('PR_RECORD_PAYMENT accepts exact remaining balance', l_balance = 0);
  assert_true('FN_PAID_TOTAL reflects both valid payments',
    fn_paid_total(l_order_id) = l_price);

  BEGIN
    pr_collect_order(
      p_order_id => l_order_id,
      p_collected_by => 'Phase V Test',
      p_collected_at => l_collected_at
    );
    RAISE_APPLICATION_ERROR(-20215, 'PR_COLLECT_ORDER accepted a non-READY order.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20141 THEN
        DBMS_OUTPUT.PUT_LINE('PASS PR_COLLECT_ORDER rejects non-READY order: ' || SQLERRM);
      ELSE
        RAISE;
      END IF;
  END;

  l_status := 'INVALID';
  BEGIN
    pr_set_order_status(l_order_id, l_status);
    RAISE_APPLICATION_ERROR(-20216, 'PR_SET_ORDER_STATUS accepted an invalid status.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20132 THEN
        DBMS_OUTPUT.PUT_LINE('PASS PR_SET_ORDER_STATUS rejects invalid status: ' || SQLERRM);
      ELSE
        RAISE;
      END IF;
  END;

  l_status := ' READY ';
  pr_set_order_status(l_order_id, l_status);
  assert_true('PR_SET_ORDER_STATUS normalizes its IN OUT status', l_status = 'READY');

  pr_collect_order(
    p_order_id => l_order_id,
    p_collected_by => 'Phase V Test',
    p_collected_at => l_collected_at
  );
  assert_true('PR_COLLECT_ORDER records a collection timestamp', l_collected_at IS NOT NULL);
  SELECT order_status INTO l_status FROM orders WHERE order_id = l_order_id;
  assert_true('PR_COLLECT_ORDER changes order status to COLLECTED', l_status = 'COLLECTED');
  SELECT COUNT(*) INTO l_count FROM collections WHERE order_id = l_order_id;
  assert_true('PR_COLLECT_ORDER inserts exactly one collection', l_count = 1);
  DBMS_OUTPUT.PUT_LINE(
    'PASS PR_COLLECT_ORDER result: status=' || l_status || ', collected_at=' ||
    TO_CHAR(l_collected_at, 'YYYY-MM-DD HH24:MI:SS')
  );

  ROLLBACK TO p5_procedure_tests_start;
  DBMS_OUTPUT.PUT_LINE('PASS procedure test data rolled back to the test savepoint');
END;
/
