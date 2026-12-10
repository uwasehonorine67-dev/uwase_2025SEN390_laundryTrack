-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Run as a mapped LT_EMPLOYEE user; verify the database rejects a weekday INSERT.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

BEGIN
  BEGIN
    INSERT INTO HONORINE_ADMIN.CUSTOMERS (FULL_NAME, CUSTOMER_CODE)
    VALUES ('Phase VI employee-role test', 'P6_ROLE_TEST');
    RAISE_APPLICATION_ERROR(-20995, 'Mapped employee DML unexpectedly succeeded.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE != -20060 THEN
        RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('PASS mapped employee blocked: ' || SQLERRM);
  END;
END;
/
