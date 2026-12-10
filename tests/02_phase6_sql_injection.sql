-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Treat an injection-shaped customer name as a literal value, not executable SQL.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON

DECLARE
  l_payload VARCHAR2(120) := q'[' OR '1'='1' --]';
  l_customer_code VARCHAR2(30) :=
    'P6_INJ_' || TO_CHAR(SYSTIMESTAMP, 'HH24MISSFF3');
  l_customer_id customers.customer_id%TYPE;
  l_count PLS_INTEGER;
  l_weekend DATE;
BEGIN
  SAVEPOINT phase6_injection_test;
  DBMS_SESSION.SET_IDENTIFIER('PHASE6_INJECTION_TEST');

  l_weekend := TRUNC(SYSDATE, 'IW') + 5;
  IF l_weekend <= TRUNC(SYSDATE) THEN
    l_weekend := l_weekend + 7;
  END IF;
  phase6_test_context_pkg.set_check_date(l_weekend);

  INSERT INTO customers (full_name, customer_code)
  VALUES (l_payload, l_customer_code)
  RETURNING customer_id INTO l_customer_id;

  SELECT COUNT(*)
    INTO l_count
    FROM customers
   WHERE customer_id = l_customer_id
     AND full_name = l_payload;
  IF l_count != 1 THEN
    RAISE_APPLICATION_ERROR(-20993, 'Injection-shaped text was not stored literally.');
  END IF;

  DELETE FROM customers WHERE customer_id = l_customer_id;
  DBMS_OUTPUT.PUT_LINE(
    'PASS: injection-shaped text was stored and matched as one literal customer name.'
  );

  phase6_test_context_pkg.clear_check_date;
  DBMS_SESSION.CLEAR_IDENTIFIER;
  ROLLBACK TO phase6_injection_test;
EXCEPTION
  WHEN OTHERS THEN
    phase6_test_context_pkg.clear_check_date;
    DBMS_SESSION.CLEAR_IDENTIFIER;
    ROLLBACK TO phase6_injection_test;
    RAISE;
END;
/
