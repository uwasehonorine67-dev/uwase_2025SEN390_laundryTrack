-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Prove every standalone and packaged Phase V program unit compiled cleanly.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON

SELECT object_name, object_type, status
FROM user_objects
WHERE object_name IN (
  'FN_ORDER_TOTAL',
  'FN_PAID_TOTAL',
  'FN_BALANCE_DUE',
  'FN_CUSTOMER_LIFETIME_VALUE',
  'PR_CREATE_ORDER',
  'PR_RECORD_PAYMENT',
  'PR_SET_ORDER_STATUS',
  'PR_COLLECT_ORDER',
  'LAUNDRYTRACK_PHASE5_PKG'
)
AND object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY')
ORDER BY object_name, object_type;

SELECT name, type, line, position, text
FROM user_errors
WHERE name IN (
  'FN_ORDER_TOTAL',
  'FN_PAID_TOTAL',
  'FN_BALANCE_DUE',
  'FN_CUSTOMER_LIFETIME_VALUE',
  'PR_CREATE_ORDER',
  'PR_RECORD_PAYMENT',
  'PR_SET_ORDER_STATUS',
  'PR_COLLECT_ORDER',
  'LAUNDRYTRACK_PHASE5_PKG'
)
ORDER BY name, sequence;

DECLARE
  l_invalid_count PLS_INTEGER;
  l_error_count PLS_INTEGER;
BEGIN
  SELECT COUNT(*)
    INTO l_invalid_count
    FROM user_objects
   WHERE object_name IN (
     'FN_ORDER_TOTAL',
     'FN_PAID_TOTAL',
     'FN_BALANCE_DUE',
     'FN_CUSTOMER_LIFETIME_VALUE',
     'PR_CREATE_ORDER',
     'PR_RECORD_PAYMENT',
     'PR_SET_ORDER_STATUS',
     'PR_COLLECT_ORDER',
     'LAUNDRYTRACK_PHASE5_PKG'
   )
     AND object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY')
     AND status <> 'VALID';

  SELECT COUNT(*)
    INTO l_error_count
    FROM user_errors
   WHERE name IN (
     'FN_ORDER_TOTAL',
     'FN_PAID_TOTAL',
     'FN_BALANCE_DUE',
     'FN_CUSTOMER_LIFETIME_VALUE',
     'PR_CREATE_ORDER',
     'PR_RECORD_PAYMENT',
     'PR_SET_ORDER_STATUS',
     'PR_COLLECT_ORDER',
     'LAUNDRYTRACK_PHASE5_PKG'
   );

  IF l_invalid_count <> 0 OR l_error_count <> 0 THEN
    RAISE_APPLICATION_ERROR(
      -20240,
      'Phase V compile check failed: invalid objects=' || l_invalid_count ||
      ', compiler errors=' || l_error_count
    );
  END IF;

  DBMS_OUTPUT.PUT_LINE('PASS all Phase V functions, procedures, and package are VALID');
END;
/
