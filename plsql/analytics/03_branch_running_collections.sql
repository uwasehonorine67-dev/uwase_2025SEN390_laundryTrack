-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Business question: how do payments accumulate at each branch during each day?
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET PAGESIZE 50
SET LINESIZE 160

SELECT b.branch_name,
       TRUNC(p.payment_date) AS payment_day,
       p.payment_date,
       p.payment_id,
       p.amount,
       SUM(p.amount) OVER (
         PARTITION BY b.branch_id, TRUNC(p.payment_date)
         ORDER BY p.payment_date, p.payment_id
         ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS running_day_total
FROM payments p
JOIN orders o ON o.order_id = p.order_id
JOIN branches b ON b.branch_id = o.branch_id
WHERE o.source_order_code IS NOT NULL
ORDER BY payment_day DESC, b.branch_name, p.payment_date, p.payment_id
FETCH FIRST 25 ROWS ONLY;
