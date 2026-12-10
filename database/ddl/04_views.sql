
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET DEFINE OFF

CREATE OR REPLACE VIEW vw_clean_laundry_orders AS
SELECT
  TRIM(orderid) AS source_order_code,
  TRIM(customerid) AS customer_code,
  TRIM(customername) AS full_name,
  CASE UPPER(TRIM(customertype))
    WHEN 'WALK-IN' THEN 'WALK-IN'
    WHEN 'REGULAR' THEN 'REGULAR'
    WHEN 'CORPORATE' THEN 'CORPORATE'
    WHEN 'VIP' THEN 'VIP'
    ELSE 'UNKNOWN'
  END AS customer_type,
  TRIM(branch) AS branch_name,
  TRIM(district) AS district,
  CASE LOWER(TRIM(servicetype))
    WHEN 'wash and fold' THEN 'Wash & Fold'
    WHEN 'wash & fold' THEN 'Wash & Fold'
    WHEN 'dry clean' THEN 'Dry Cleaning'
    WHEN 'dry cleaning' THEN 'Dry Cleaning'
    WHEN 'duvet & bedding' THEN 'Duvet & Bedding'
    WHEN 'ironing only' THEN 'Ironing Only'
    WHEN 'express wash' THEN 'Express Wash'
  END AS service_name,
  TO_NUMBER(TRIM(quantity)) AS quantity,
  TO_NUMBER(TRIM(unitprice)) AS unit_price,
  TO_DATE(TRIM(orderdate), 'YYYY-MM-DD') AS order_date,
  TO_DATE(NULLIF(TRIM(pickupdate), ''), 'YYYY-MM-DD') AS pickup_date,
  CASE LOWER(TRIM(paymentmethod))
    WHEN 'cash' THEN 'CASH'
    WHEN 'mobile money' THEN 'MOBILE_MONEY'
    WHEN 'card' THEN 'CARD'
    WHEN 'bank transfer' THEN 'BANK'
    WHEN 'bank' THEN 'BANK'
    ELSE 'UNKNOWN'
  END AS payment_method,
  CASE
    WHEN UPPER(TRIM(revenue)) = 'ERROR'
      THEN TO_NUMBER(TRIM(quantity)) * TO_NUMBER(TRIM(unitprice))
    ELSE TO_NUMBER(REPLACE(TRIM(revenue), ',', ''))
  END AS revenue_amount,
  TO_NUMBER(REPLACE(TRIM(totalexpense), ',', '')) AS total_expense,
  CASE WHEN UPPER(TRIM(revenue)) = 'ERROR' THEN 'Y' ELSE 'N' END
    AS revenue_recomputed,
  CASE WHEN TRIM(customertype) IS NULL THEN 'Y' ELSE 'N' END
    AS customer_type_defaulted,
  CASE WHEN TRIM(paymentmethod) IS NULL THEN 'Y' ELSE 'N' END
    AS payment_method_defaulted
FROM raw_laundry_orders_stg;

CREATE OR REPLACE VIEW vw_order_report AS
WITH line_totals AS (
  SELECT oi.order_id,
         SUM(oi.quantity * oi.unit_price_snapshot) AS order_total,
         SUM(oi.quantity) AS quantity_total
  FROM order_items oi
  GROUP BY oi.order_id
),
payment_totals AS (
  SELECT p.order_id, SUM(p.amount) AS paid_total
  FROM payments p
  GROUP BY p.order_id
),
collection_totals AS (
  SELECT c.order_id, MAX(c.collected_at) AS collected_at
  FROM collections c
  GROUP BY c.order_id
)
SELECT o.order_id,
       o.source_order_code,
       c.customer_code,
       c.full_name,
       b.branch_name,
       b.district,
       o.order_date,
       o.due_date,
       o.pickup_date,
       o.order_status,
       NVL(lt.quantity_total, 0) AS quantity_total,
       NVL(lt.order_total, 0) AS order_total,
       NVL(pt.paid_total, 0) AS paid_total,
       GREATEST(NVL(lt.order_total, 0) - NVL(pt.paid_total, 0), 0)
         AS balance_due,
       o.total_expense,
       NVL(lt.order_total, 0) - o.total_expense AS gross_margin,
       ct.collected_at
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
LEFT JOIN branches b ON b.branch_id = o.branch_id
LEFT JOIN line_totals lt ON lt.order_id = o.order_id
LEFT JOIN payment_totals pt ON pt.order_id = o.order_id
LEFT JOIN collection_totals ct ON ct.order_id = o.order_id;

CREATE OR REPLACE VIEW vw_daily_summary AS
SELECT TRUNC(order_date) AS order_day,
       branch_name,
       COUNT(*) AS order_count,
       SUM(order_total) AS revenue_total,
       SUM(paid_total) AS payments_total,
       SUM(total_expense) AS expense_total,
       SUM(gross_margin) AS gross_margin
FROM vw_order_report
GROUP BY TRUNC(order_date), branch_name;

CREATE OR REPLACE VIEW vw_branch_readonly AS
SELECT branch_id, branch_name, district
FROM branches
WITH READ ONLY CONSTRAINT ck_vw_branch_readonly;
