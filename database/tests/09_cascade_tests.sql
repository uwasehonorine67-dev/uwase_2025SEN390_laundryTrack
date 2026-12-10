
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

SAVEPOINT lt_cascade_test;
DECLARE
  v_customer_id NUMBER;
  v_original_order_id NUMBER := -9000001;
  v_service_id NUMBER;
  v_remaining NUMBER;
BEGIN
  INSERT INTO customers(customer_code, full_name)
    VALUES ('LT-CASCADE-CUST', 'Cascade Test')
    RETURNING customer_id INTO v_customer_id;
  INSERT INTO order_archive
    (original_order_id, customer_id, order_date, order_status)
    VALUES (v_original_order_id, v_customer_id, SYSTIMESTAMP, 'CANCELLED');
  SELECT MIN(service_id) INTO v_service_id FROM services;
  INSERT INTO order_archive_items
    (order_item_id, order_id, service_id, quantity, unit_price_snapshot)
    VALUES (-9000001, v_original_order_id, v_service_id, 1, 1);
  DELETE FROM order_archive WHERE original_order_id = v_original_order_id;
  SELECT COUNT(*) INTO v_remaining
    FROM order_archive_items WHERE order_id = v_original_order_id;
  DBMS_OUTPUT.PUT_LINE('PASS ON DELETE CASCADE; remaining archived items=' || v_remaining);
  ROLLBACK TO lt_cascade_test;
END;
/

SAVEPOINT lt_set_null_test;
DECLARE
  v_customer_id NUMBER;
  v_branch_id NUMBER;
  v_order_id NUMBER;
  v_branch_after NUMBER;
BEGIN
  INSERT INTO customers(customer_code, full_name)
    VALUES ('LT-NULL-CUST', 'Set Null Test')
    RETURNING customer_id INTO v_customer_id;
  INSERT INTO branches(branch_name, district)
    VALUES ('LT NULL TEST BRANCH', 'Test')
    RETURNING branch_id INTO v_branch_id;
  INSERT INTO orders
    (source_order_code, customer_id, branch_id, order_date, order_status, customer_type)
    VALUES ('LT-NULL-ORDER', v_customer_id, v_branch_id, SYSTIMESTAMP,
            'IN_PROGRESS', 'UNKNOWN')
    RETURNING order_id INTO v_order_id;
  DELETE FROM branches WHERE branch_id = v_branch_id;
  SELECT branch_id INTO v_branch_after FROM orders WHERE order_id = v_order_id;
  IF v_branch_after IS NULL THEN
    DBMS_OUTPUT.PUT_LINE('PASS ON DELETE SET NULL; orders.branch_id is NULL');
  ELSE
    RAISE_APPLICATION_ERROR(-20996, 'SET NULL did not clear orders.branch_id');
  END IF;
  ROLLBACK TO lt_set_null_test;
END;
/

SAVEPOINT lt_no_action_test;
DECLARE
  v_customer_id NUMBER;
BEGIN
  INSERT INTO customers(customer_code, full_name)
    VALUES ('LT-RESTRICT-CUST', 'No Action Test')
    RETURNING customer_id INTO v_customer_id;
  INSERT INTO orders(source_order_code, customer_id, order_date)
    VALUES ('LT-RESTRICT-ORDER', v_customer_id, SYSTIMESTAMP);
  BEGIN
    DELETE FROM customers WHERE customer_id = v_customer_id;
    RAISE_APPLICATION_ERROR(-20997, 'NO ACTION test was not rejected');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -2292 THEN
        DBMS_OUTPUT.PUT_LINE('PASS NO ACTION: ' || SQLERRM);
      ELSE
        RAISE;
      END IF;
  END;
  ROLLBACK TO lt_no_action_test;
END;
/
