-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Install Phase VI policy, triggers, roles, and holiday data in the current PDB.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON
SET LINESIZE 220
SET PAGESIZE 100

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

@plsql\triggers\01_phase6_tables.sql
@plsql\triggers\09_phase6_name_constraints.sql
@plsql\triggers\02_phase6_audit_package.sql
@plsql\triggers\03_phase6_policy_package.sql
@plsql\triggers\04_phase6_test_context.sql
@plsql\triggers\05_phase6_simple_triggers.sql
@plsql\triggers\06_phase6_orders_compound_trigger.sql
@plsql\triggers\07_phase6_unified_audit.sql
@plsql\triggers\08_phase6_seed_holidays.sql
