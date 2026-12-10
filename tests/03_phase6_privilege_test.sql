-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Run this script after connecting as a test user with CREATE SESSION only.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

BEGIN
  BEGIN
    EXECUTE IMMEDIATE
      'INSERT INTO HONORINE_ADMIN.CUSTOMERS (FULL_NAME) VALUES (''No privilege test'')';
    RAISE_APPLICATION_ERROR(-20994, 'DML unexpectedly succeeded for an ungranted user.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE != -1031 THEN
        RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('PASS: Oracle rejected the INSERT with ORA-01031: insufficient privileges.');
  END;
END;
/
