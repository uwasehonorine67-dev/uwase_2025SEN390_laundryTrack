-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Business question: what is each imported customer's latest order?
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET PAGESIZE 50
SET LINESIZE 160

WITH customer_orders AS (
  SELECT c.customer_code,
         c.full_name,
         o.source_order_code,
         o.order_date,
         o.order_status,
         ROW_NUMBER() OVER (
           PARTITION BY c.customer_id
           ORDER BY o.order_date DESC, o.order_id DESC
         ) AS order_position
    FROM customers c
    JOIN orders o ON o.customer_id = c.customer_id
   WHERE o.source_order_code IS NOT NULL
)
SELECT customer_code, full_name, source_order_code, order_date, order_status
FROM customer_orders
WHERE order_position = 1
ORDER BY customer_code
FETCH FIRST 25 ROWS ONLY;
