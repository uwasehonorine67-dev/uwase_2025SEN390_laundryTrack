-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Business question: how does each payment compare with the customer's prior payment?
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET PAGESIZE 50
SET LINESIZE 160

WITH payment_history AS (
  SELECT c.customer_code,
         p.payment_id,
         p.payment_date,
         p.amount,
         LAG(p.amount) OVER (
           PARTITION BY c.customer_id
           ORDER BY p.payment_date, p.payment_id
         ) AS previous_payment
    FROM payments p
    JOIN orders o ON o.order_id = p.order_id
    JOIN customers c ON c.customer_id = o.customer_id
   WHERE o.source_order_code IS NOT NULL
)
SELECT customer_code, payment_date, amount, previous_payment,
       amount - previous_payment AS change_from_previous
FROM payment_history
ORDER BY payment_date DESC, payment_id DESC
FETCH FIRST 25 ROWS ONLY;
