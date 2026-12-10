-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Phase VI: autonomous audit writes survive the caller's statement rollback.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE PACKAGE phase6_audit_pkg AS
  FUNCTION log_attempt(
    p_db_username IN VARCHAR2,
    p_table_name IN VARCHAR2,
    p_operation IN VARCHAR2,
    p_result IN VARCHAR2,
    p_business_date IN DATE,
    p_holiday_name IN VARCHAR2 DEFAULT NULL,
    p_error_code IN NUMBER DEFAULT NULL,
    p_error_message IN VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER;

  PROCEDURE set_affected_rows(
    p_audit_id IN NUMBER,
    p_affected_rows IN PLS_INTEGER
  );
END phase6_audit_pkg;
/

CREATE OR REPLACE PACKAGE BODY phase6_audit_pkg AS
  FUNCTION log_attempt(
    p_db_username IN VARCHAR2,
    p_table_name IN VARCHAR2,
    p_operation IN VARCHAR2,
    p_result IN VARCHAR2,
    p_business_date IN DATE,
    p_holiday_name IN VARCHAR2 DEFAULT NULL,
    p_error_code IN NUMBER DEFAULT NULL,
    p_error_message IN VARCHAR2 DEFAULT NULL
  ) RETURN NUMBER IS
    PRAGMA AUTONOMOUS_TRANSACTION;
    l_audit_id dml_audit_log.audit_id%TYPE;
  BEGIN
    INSERT INTO dml_audit_log (
      db_username,
      table_name,
      operation,
      result,
      business_date,
      holiday_name,
      error_code,
      error_message,
      client_identifier
    ) VALUES (
      p_db_username,
      UPPER(p_table_name),
      UPPER(p_operation),
      UPPER(p_result),
      TRUNC(p_business_date),
      p_holiday_name,
      p_error_code,
      SUBSTR(p_error_message, 1, 1000),
      SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER')
    )
    RETURNING audit_id INTO l_audit_id;

    COMMIT;
    RETURN l_audit_id;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END log_attempt;

  PROCEDURE set_affected_rows(
    p_audit_id IN NUMBER,
    p_affected_rows IN PLS_INTEGER
  ) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    UPDATE dml_audit_log
       SET affected_rows = p_affected_rows
     WHERE audit_id = p_audit_id;

    IF SQL%ROWCOUNT != 1 THEN
      RAISE_APPLICATION_ERROR(-20062, 'Audit event was not found.');
    END IF;

    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END set_affected_rows;
END phase6_audit_pkg;
/
