-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Run each Phase V window-function analysis and display its sample results.
WHENEVER SQLERROR EXIT SQL.SQLCODE

@plsql\analytics\01_daily_branch_order_ranking.sql
@plsql\analytics\02_customer_payment_change.sql
@plsql\analytics\03_branch_running_collections.sql
@plsql\analytics\04_latest_customer_order.sql
