
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

SAVEPOINT lt_pk_test;
DECLARE
  v_id NUMBER;
BEGIN
  INSERT INTO branches(branch_id, branch_name, district)
    VALUES (-9000001, 'LT PK TEST A', 'Test')
    RETURNING branch_id INTO v_id;
  BEGIN
    INSERT INTO branches(branch_id, branch_name, district)
      VALUES (v_id, 'LT PK TEST B', 'Test');
    RAISE_APPLICATION_ERROR(-20991, 'PK test was not rejected');
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      DBMS_OUTPUT.PUT_LINE('PASS primary key: ' || SQLERRM);
  END;
  ROLLBACK TO lt_pk_test;
END;
/

SAVEPOINT lt_uq_test;
BEGIN
  INSERT INTO branches(branch_name, district)
    VALUES ('LT UNIQUE TEST', 'Test');
  BEGIN
    INSERT INTO branches(branch_name, district)
      VALUES ('LT UNIQUE TEST', 'Other');
    RAISE_APPLICATION_ERROR(-20992, 'UQ test was not rejected');
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      DBMS_OUTPUT.PUT_LINE('PASS unique: ' || SQLERRM);
  END;
  ROLLBACK TO lt_uq_test;
END;
/

SAVEPOINT lt_case_unique_test;
BEGIN
  INSERT INTO branches(branch_name, district)
    VALUES ('LT CASE TEST', 'Test');
  BEGIN
    INSERT INTO branches(branch_name, district)
      VALUES ('lt case test', 'Other');
    RAISE_APPLICATION_ERROR(-20999, 'Case-insensitive UQ test was not rejected');
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      DBMS_OUTPUT.PUT_LINE('PASS function-based unique index: ' || SQLERRM);
  END;
  ROLLBACK TO lt_case_unique_test;
END;
/

SAVEPOINT lt_nn_test;
BEGIN
  INSERT INTO customers(customer_code, full_name)
    VALUES ('LT-NN-TEST', NULL);
  RAISE_APPLICATION_ERROR(-20993, 'NOT NULL test was not rejected');
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE = -1400 THEN
      DBMS_OUTPUT.PUT_LINE('PASS not null: ' || SQLERRM);
      ROLLBACK TO lt_nn_test;
    ELSE
      RAISE;
    END IF;
END;
/

SAVEPOINT lt_ck_test;
BEGIN
  INSERT INTO services(service_name, current_price)
    VALUES ('LT CHECK TEST', -1);
  RAISE_APPLICATION_ERROR(-20994, 'CHECK test was not rejected');
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE = -2290 THEN
      DBMS_OUTPUT.PUT_LINE('PASS check: ' || SQLERRM);
      ROLLBACK TO lt_ck_test;
    ELSE
      RAISE;
    END IF;
END;
/

SAVEPOINT lt_fk_test;
BEGIN
  INSERT INTO orders(source_order_code, customer_id, order_date)
    VALUES ('LT-FK-TEST', -9000001, SYSTIMESTAMP);
  RAISE_APPLICATION_ERROR(-20995, 'FK test was not rejected');
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE = -2291 THEN
      DBMS_OUTPUT.PUT_LINE('PASS foreign key: ' || SQLERRM);
      ROLLBACK TO lt_fk_test;
    ELSE
      RAISE;
    END IF;
END;
/

SAVEPOINT lt_default_test;
INSERT INTO customers(customer_code, full_name)
  VALUES ('LT-DEFAULT-TEST', 'Default Test');
INSERT INTO orders(source_order_code, customer_id, order_date)
SELECT 'LT-DEFAULT-ORDER', customer_id, SYSTIMESTAMP
FROM customers WHERE customer_code = 'LT-DEFAULT-TEST';
SELECT order_status, customer_type, total_expense
FROM orders WHERE source_order_code = 'LT-DEFAULT-ORDER';
ROLLBACK TO lt_default_test;
ROLLBACK;
