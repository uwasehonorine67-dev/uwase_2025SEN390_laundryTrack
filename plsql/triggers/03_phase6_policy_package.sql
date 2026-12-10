-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Phase VI: employee weekday and public-holiday DML policy.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE PACKAGE phase6_policy_pkg AS
  FUNCTION fn_day_type(p_check_date IN DATE) RETURN VARCHAR2;

  FUNCTION fn_is_upcoming_month_holiday(
    p_holiday_date IN DATE
  ) RETURN CHAR;

  FUNCTION begin_dml(
    p_table_name IN VARCHAR2,
    p_operation IN VARCHAR2
  ) RETURN NUMBER;
END phase6_policy_pkg;
/

CREATE OR REPLACE PACKAGE BODY phase6_policy_pkg AS
  FUNCTION fn_day_type(p_check_date IN DATE) RETURN VARCHAR2 IS
    l_holiday_name holidays.holiday_name%TYPE;
  BEGIN
    IF p_check_date IS NULL THEN
      RAISE_APPLICATION_ERROR(-20063, 'A date is required for policy evaluation.');
    END IF;

    BEGIN
      SELECT holiday_name
        INTO l_holiday_name
        FROM holidays
       WHERE holiday_date = TRUNC(p_check_date);
      RETURN 'HOLIDAY';
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        NULL;
    END;

    IF TRUNC(p_check_date) - TRUNC(p_check_date, 'IW') BETWEEN 0 AND 4 THEN
      RETURN 'WEEKDAY';
    END IF;

    RETURN 'WEEKEND';
  END fn_day_type;

  FUNCTION fn_is_upcoming_month_holiday(
    p_holiday_date IN DATE
  ) RETURN CHAR IS
    l_month_start DATE := TRUNC(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1), 'MM');
    l_next_month_start DATE;
    l_holiday_count PLS_INTEGER;
  BEGIN
    IF p_holiday_date IS NULL THEN
      RAISE_APPLICATION_ERROR(-20063, 'A holiday date is required.');
    END IF;

    l_next_month_start := ADD_MONTHS(l_month_start, 1);
    IF p_holiday_date < l_month_start OR p_holiday_date >= l_next_month_start THEN
      RETURN 'N';
    END IF;

    SELECT COUNT(*)
      INTO l_holiday_count
      FROM holidays
     WHERE holiday_date = TRUNC(p_holiday_date);

    IF l_holiday_count = 1 THEN
      RETURN 'Y';
    END IF;

    RETURN 'N';
  END fn_is_upcoming_month_holiday;

  FUNCTION begin_dml(
    p_table_name IN VARCHAR2,
    p_operation IN VARCHAR2
  ) RETURN NUMBER IS
    l_business_date DATE;
    l_holiday_name holidays.holiday_name%TYPE;
    l_day_type VARCHAR2(10);
    l_employee_count PLS_INTEGER;
    l_audit_id dml_audit_log.audit_id%TYPE;
    l_error_message VARCHAR2(1000);
    l_context_date VARCHAR2(14);
    l_session_user VARCHAR2(128) := SYS_CONTEXT('USERENV', 'SESSION_USER');
  BEGIN
    l_context_date := SYS_CONTEXT('LT_PHASE6_CTX', 'CHECK_DATE');
    IF l_context_date IS NULL THEN
      l_business_date := TRUNC(SYSDATE);
    ELSE
      l_business_date := TO_DATE(l_context_date, 'YYYYMMDDHH24MISS');
    END IF;

    SELECT COUNT(*)
      INTO l_employee_count
      FROM phase6_employee_users
     WHERE db_username = UPPER(l_session_user)
       AND enabled = 'Y';

    l_day_type := fn_day_type(l_business_date);
    IF l_day_type = 'HOLIDAY' THEN
      BEGIN
        SELECT holiday_name
          INTO l_holiday_name
          FROM holidays
         WHERE holiday_date = TRUNC(l_business_date);
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          l_holiday_name := NULL;
      END;
    END IF;

    -- DML policy is tied to SESSION_USER; provision application accounts in PHASE6_EMPLOYEE_USERS.
    IF l_employee_count > 0
       AND l_day_type IN ('WEEKDAY', 'HOLIDAY') THEN
      IF l_day_type = 'HOLIDAY' THEN
        IF l_holiday_name IS NULL THEN
          l_error_message := 'Employee DML is blocked on a registered public holiday (' ||
            TO_CHAR(l_business_date, 'YYYY-MM-DD') || ').';
        ELSE
          l_error_message := 'Employee DML is blocked on public holiday "' ||
            l_holiday_name || '" (' || TO_CHAR(l_business_date, 'YYYY-MM-DD') || ').';
        END IF;
      ELSE
        l_error_message := 'Employee DML is blocked on weekdays (' ||
          TO_CHAR(l_business_date, 'YYYY-MM-DD') || ').';
      END IF;

      l_audit_id := phase6_audit_pkg.log_attempt(
        l_session_user, p_table_name, p_operation, 'DENIED',
        l_business_date, l_holiday_name, -20060, l_error_message
      );
      RAISE_APPLICATION_ERROR(-20060, l_error_message);
    END IF;

    l_audit_id := phase6_audit_pkg.log_attempt(
      l_session_user, p_table_name, p_operation, 'ALLOWED',
      l_business_date, l_holiday_name
    );
    RETURN l_audit_id;
  END begin_dml;
END phase6_policy_pkg;
/
