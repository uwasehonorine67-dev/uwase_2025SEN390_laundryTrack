-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Business question: which orders contribute the most value per branch/day?
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET PAGESIZE 50
SET LINESIZE 160

WITH ranked_orders AS (
  SELECT r.branch_name,
         TRUNC(r.order_date) AS order_day,
         r.source_order_code,
         r.order_total,
         DENSE_RANK() OVER (
           PARTITION BY r.branch_name, TRUNC(r.order_date)
           ORDER BY r.order_total DESC
         ) AS value_rank
    FROM vw_order_report r
   WHERE r.source_order_code IS NOT NULL
)
SELECT branch_name, order_day, source_order_code, order_total, value_rank
FROM ranked_orders
ORDER BY order_day DESC, branch_name, value_rank, source_order_code
FETCH FIRST 25 ROWS ONLY;
