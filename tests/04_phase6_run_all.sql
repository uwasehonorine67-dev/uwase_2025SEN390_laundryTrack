-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Run Phase VI policy tests and inspect object, trigger, and constraint status.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON
SET LINESIZE 220
SET PAGESIZE 100

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

@tests\01_phase6_trigger_audit_tests.sql
@tests\02_phase6_sql_injection.sql

SELECT object_name, object_type, status
  FROM user_objects
 WHERE object_name LIKE 'TRG_P6%'
    OR object_name LIKE 'PHASE6%'
    OR object_name IN ('DML_AUDIT_LOG', 'HOLIDAYS')
 ORDER BY object_type, object_name;

SELECT constraint_name, table_name, constraint_type, status, validated
  FROM user_constraints
 WHERE table_name IN ('HOLIDAYS', 'PHASE6_EMPLOYEE_USERS', 'DML_AUDIT_LOG')
 ORDER BY table_name, constraint_name;

SELECT name, type, line, text
  FROM user_errors
 WHERE name LIKE 'TRG_P6%'
    OR name LIKE 'PHASE6%'
 ORDER BY name, sequence;
