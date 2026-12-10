-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Phase VI: owner-only date simulation for repeatable policy tests.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE PACKAGE phase6_test_context_pkg AS
  PROCEDURE set_check_date(p_check_date IN DATE);
  PROCEDURE clear_check_date;
END phase6_test_context_pkg;
/

CREATE CONTEXT lt_phase6_ctx USING phase6_test_context_pkg;

CREATE OR REPLACE PACKAGE BODY phase6_test_context_pkg AS
  PROCEDURE set_check_date(p_check_date IN DATE) IS
  BEGIN
    IF p_check_date IS NULL THEN
      RAISE_APPLICATION_ERROR(-20064, 'A test date is required.');
    END IF;

    DBMS_SESSION.SET_CONTEXT(
      'LT_PHASE6_CTX',
      'CHECK_DATE',
      TO_CHAR(p_check_date, 'YYYYMMDDHH24MISS')
    );
  END set_check_date;

  PROCEDURE clear_check_date IS
  BEGIN
    DBMS_SESSION.CLEAR_CONTEXT('LT_PHASE6_CTX');
  END clear_check_date;
END phase6_test_context_pkg;
/
