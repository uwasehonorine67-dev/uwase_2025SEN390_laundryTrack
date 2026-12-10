
-- Trace a multi-row grouped payment/order report for TKPROF comparison.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET LINESIZE 220
SET PAGESIZE 100

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'LT_P6_SUMMARY';
ALTER SESSION SET SQL_TRACE = TRUE;

SELECT TRUNC(o.order_date) AS order_day,
       o.order_status,
       COUNT(DISTINCT o.order_id) AS order_count,
       NVL(SUM(p.amount), 0) AS payment_total
  FROM orders o
  LEFT JOIN payments p ON p.order_id = o.order_id
 GROUP BY TRUNC(o.order_date), o.order_status
 ORDER BY order_day, o.order_status;

ALTER SESSION SET SQL_TRACE = FALSE;
SELECT value AS trace_file
  FROM v$diag_info
 WHERE name = 'Default Trace File';
