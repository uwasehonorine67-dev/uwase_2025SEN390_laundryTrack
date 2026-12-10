-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Install Phase V objects, validate them, and run every test and analysis.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON
SET PAGESIZE 100
SET LINESIZE 220

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

@plsql\functions\01_fn_order_total.sql
@plsql\functions\02_fn_paid_total.sql
@plsql\functions\03_fn_balance_due.sql
@plsql\functions\04_fn_customer_lifetime_value.sql

@plsql\procedures\01_pr_create_order.sql
@plsql\procedures\02_pr_record_payment.sql
@plsql\procedures\03_pr_set_order_status.sql
@plsql\procedures\04_pr_collect_order.sql

@plsql\packages\01_laundrytrack_phase5_pkg_spec.sql
@plsql\packages\02_laundrytrack_phase5_pkg_body.sql

@tests\04_phase5_compile.sql
@tests\01_phase5_functions.sql
@tests\02_phase5_procedures.sql
@tests\03_phase5_archive_batch.sql
@tests\05_phase5_analytics.sql
