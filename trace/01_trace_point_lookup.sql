
-- Trace a selective order/customer lookup for TKPROF comparison.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET LINESIZE 220
SET PAGESIZE 100

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'LT_P6_POINT';
ALTER SESSION SET SQL_TRACE = TRUE;

SELECT o.order_id,
       c.full_name,
       o.order_date,
       o.order_status,
       o.total_expense
  FROM orders o
  JOIN customers c ON c.customer_id = o.customer_id
 WHERE o.order_id = (SELECT MAX(order_id) FROM orders);

ALTER SESSION SET SQL_TRACE = FALSE;
SELECT value AS trace_file
  FROM v$diag_info
 WHERE name = 'Default Trace File';
