-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Verify weekday denial, weekend allowance, holiday denial, and durable auditing.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON
SET LINESIZE 220
SET PAGESIZE 100

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

DECLARE
  l_weekday DATE := TRUNC(SYSDATE) + 1;
  l_weekend DATE;
  l_upcoming_month DATE := TRUNC(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1), 'MM');
  l_customer_id customers.customer_id%TYPE;
  l_order_id orders.order_id%TYPE;
  l_code VARCHAR2(30);
  l_holiday_name holidays.holiday_name%TYPE;
  l_employee_count PLS_INTEGER;
  l_holiday_count PLS_INTEGER;
  l_audit_count PLS_INTEGER;
  l_denied_count PLS_INTEGER;
  l_allowed_count PLS_INTEGER;
  l_logged_order_rows PLS_INTEGER;
  l_test_id VARCHAR2(64) :=
    'PHASE6_TEST_' || TO_CHAR(SYSTIMESTAMP, 'YYYYMMDDHH24MISSFF3');
  l_error VARCHAR2(1000);

  PROCEDURE assert_true(p_condition IN BOOLEAN, p_message IN VARCHAR2) IS
  BEGIN
    IF p_condition IS NULL OR NOT p_condition THEN
      RAISE_APPLICATION_ERROR(-20990, p_message);
    END IF;
  END assert_true;

BEGIN
  SAVEPOINT phase6_trigger_test;
  DBMS_SESSION.SET_IDENTIFIER(l_test_id);

  l_weekend := TRUNC(SYSDATE, 'IW') + 5;
  IF l_weekend <= TRUNC(SYSDATE) THEN
    l_weekend := l_weekend + 7;
  END IF;

  phase6_test_context_pkg.set_check_date(l_weekend);

  SELECT COUNT(*)
    INTO l_holiday_count
    FROM holidays
   WHERE holiday_date = l_upcoming_month;
  IF l_holiday_count = 0 THEN
    INSERT INTO holidays (holiday_date, holiday_name)
    VALUES (l_upcoming_month, 'Phase VI test public holiday');
  END IF;

  SELECT holiday_name
    INTO l_holiday_name
    FROM holidays
   WHERE holiday_date = l_upcoming_month;

  assert_true(
    phase6_policy_pkg.fn_is_upcoming_month_holiday(l_upcoming_month) = 'Y',
    'The upcoming-month holiday was not recognized.'
  );
  assert_true(
    phase6_policy_pkg.fn_is_upcoming_month_holiday(ADD_MONTHS(l_upcoming_month, 1)) = 'N',
    'A date outside the upcoming month was incorrectly recognized.'
  );

  assert_true(
    phase6_policy_pkg.fn_day_type(l_weekend) = 'WEEKEND',
    'The policy function did not recognize the weekend.'
  );
  assert_true(
    phase6_policy_pkg.fn_day_type(l_upcoming_month) = 'HOLIDAY',
    'The policy function did not recognize the public holiday.'
  );

  l_weekday := TRUNC(SYSDATE) + 1;
  IF l_weekday - TRUNC(l_weekday, 'IW') > 4 THEN
    l_weekday := TRUNC(l_weekday, 'IW') + 7;
  END IF;
  assert_true(
    phase6_policy_pkg.fn_day_type(l_weekday) = 'WEEKDAY',
    'The policy function did not recognize the weekday.'
  );

  SELECT COUNT(*)
    INTO l_employee_count
    FROM phase6_employee_users
   WHERE db_username = UPPER(SYS_CONTEXT('USERENV', 'SESSION_USER'))
     AND enabled = 'Y';
  IF l_employee_count = 0 THEN
    INSERT INTO phase6_employee_users (db_username)
    VALUES (UPPER(SYS_CONTEXT('USERENV', 'SESSION_USER')));
  END IF;

  l_code := 'P6_' || TO_CHAR(SYSTIMESTAMP, 'YYYYMMDDHH24MISSFF3');
  INSERT INTO customers (full_name, customer_code)
  VALUES ('Phase VI trigger fixture', l_code)
  RETURNING customer_id INTO l_customer_id;

  phase6_test_context_pkg.set_check_date(l_weekday);

  BEGIN
    INSERT INTO customers (full_name, customer_code)
    VALUES ('Denied weekday insert', l_code || 'I');
    RAISE_APPLICATION_ERROR(-20992, 'Weekday INSERT unexpectedly succeeded.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE != -20060 THEN
        RAISE;
      END IF;
      l_error := SQLERRM;
      assert_true(INSTR(l_error, 'Employee DML is blocked') > 0, 'Unclear INSERT denial.');
      DBMS_OUTPUT.PUT_LINE('PASS weekday INSERT: ' || l_error);
  END;

  BEGIN
    UPDATE customers
       SET full_name = 'Denied weekday update'
     WHERE customer_id = l_customer_id;
    RAISE_APPLICATION_ERROR(-20992, 'Weekday UPDATE unexpectedly succeeded.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE != -20060 THEN
        RAISE;
      END IF;
      l_error := SQLERRM;
      assert_true(INSTR(l_error, 'Employee DML is blocked') > 0, 'Unclear UPDATE denial.');
      DBMS_OUTPUT.PUT_LINE('PASS weekday UPDATE: ' || l_error);
  END;

  BEGIN
    DELETE FROM customers WHERE customer_id = l_customer_id;
    RAISE_APPLICATION_ERROR(-20992, 'Weekday DELETE unexpectedly succeeded.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE != -20060 THEN
        RAISE;
      END IF;
      l_error := SQLERRM;
      assert_true(INSTR(l_error, 'Employee DML is blocked') > 0, 'Unclear DELETE denial.');
      DBMS_OUTPUT.PUT_LINE('PASS weekday DELETE: ' || l_error);
  END;

  SELECT COUNT(*)
    INTO l_audit_count
    FROM customers
   WHERE customer_id = l_customer_id
     AND full_name = 'Phase VI trigger fixture';
  assert_true(l_audit_count = 1, 'A denied UPDATE or DELETE changed its target row.');

  phase6_test_context_pkg.set_check_date(l_weekend);
  INSERT INTO customers (full_name, customer_code)
  VALUES ('Allowed weekend insert', l_code || 'W');

  INSERT INTO orders (customer_id)
  VALUES (l_customer_id)
  RETURNING order_id INTO l_order_id;

  SELECT affected_rows
    INTO l_logged_order_rows
    FROM dml_audit_log
   WHERE client_identifier = l_test_id
     AND db_username = UPPER(SYS_CONTEXT('USERENV', 'SESSION_USER'))
     AND table_name = 'ORDERS'
     AND operation = 'INSERT'
     AND result = 'ALLOWED'
     AND event_timestamp >= SYSTIMESTAMP - INTERVAL '10' MINUTE
   ORDER BY audit_id DESC
   FETCH FIRST 1 ROW ONLY;
  assert_true(l_logged_order_rows = 1, 'Compound trigger did not audit one affected order row.');

  phase6_test_context_pkg.set_check_date(l_upcoming_month);
  BEGIN
    INSERT INTO customers (full_name, customer_code)
    VALUES ('Denied holiday insert', l_code || 'H');
    RAISE_APPLICATION_ERROR(-20992, 'Holiday INSERT unexpectedly succeeded.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE != -20060 THEN
        RAISE;
      END IF;
      l_error := SQLERRM;
      assert_true(INSTR(l_error, 'public holiday') > 0, 'Holiday denial did not identify the reason.');
      DBMS_OUTPUT.PUT_LINE('PASS holiday INSERT: ' || l_error);
  END;

  SELECT COUNT(*)
    INTO l_denied_count
    FROM dml_audit_log
   WHERE client_identifier = l_test_id
     AND db_username = UPPER(SYS_CONTEXT('USERENV', 'SESSION_USER'))
     AND result = 'DENIED'
     AND event_timestamp >= SYSTIMESTAMP - INTERVAL '10' MINUTE;
  assert_true(l_denied_count >= 4, 'Not every denied statement was retained in the audit log.');

  SELECT COUNT(*)
    INTO l_allowed_count
    FROM dml_audit_log
   WHERE client_identifier = l_test_id
     AND db_username = UPPER(SYS_CONTEXT('USERENV', 'SESSION_USER'))
     AND result = 'ALLOWED'
     AND event_timestamp >= SYSTIMESTAMP - INTERVAL '10' MINUTE;
  assert_true(l_allowed_count >= 3, 'Expected allowed operations are missing from the audit log.');

  SELECT COUNT(*)
    INTO l_audit_count
    FROM dml_audit_log
   WHERE client_identifier = l_test_id
     AND db_username = UPPER(SYS_CONTEXT('USERENV', 'SESSION_USER'))
     AND table_name = 'CUSTOMERS'
     AND operation IN ('INSERT', 'UPDATE', 'DELETE')
     AND result = 'DENIED'
     AND error_message IS NOT NULL;
  assert_true(l_audit_count >= 4, 'Audit entries are missing user, operation, result, or error details.');

  DBMS_OUTPUT.PUT_LINE('PASS audit persistence: ' || l_denied_count || ' denied, ' ||
    l_allowed_count || ' allowed; database user=' ||
    SYS_CONTEXT('USERENV', 'SESSION_USER') || '; holiday=' || l_holiday_name);
  DBMS_OUTPUT.PUT_LINE('Simulated weekday=' || TO_CHAR(l_weekday, 'YYYY-MM-DD') ||
    ', weekend=' || TO_CHAR(l_weekend, 'YYYY-MM-DD') ||
    ', upcoming holiday=' || TO_CHAR(l_upcoming_month, 'YYYY-MM-DD'));
  DBMS_OUTPUT.PUT_LINE('PASS compound trigger: ORDERS audit row count=' || l_logged_order_rows);

  phase6_test_context_pkg.clear_check_date;
  DBMS_SESSION.CLEAR_IDENTIFIER;
  ROLLBACK TO phase6_trigger_test;
EXCEPTION
  WHEN OTHERS THEN
    phase6_test_context_pkg.clear_check_date;
    DBMS_SESSION.CLEAR_IDENTIFIER;
    ROLLBACK TO phase6_trigger_test;
    RAISE;
END;
/
