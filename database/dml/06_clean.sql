
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET PAGESIZE 100
SET LINESIZE 180

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

SELECT COUNT(*) AS staging_rows,
       COUNT(DISTINCT TRIM(orderid)) AS distinct_order_codes
FROM raw_laundry_orders_stg;

SELECT
  SUM(CASE WHEN UPPER(TRIM(revenue)) = 'ERROR' THEN 1 ELSE 0 END)
    AS revenue_recomputed_rows,
  SUM(CASE WHEN TRIM(customertype) IS NULL THEN 1 ELSE 0 END)
    AS customer_type_defaulted_rows,
  SUM(CASE WHEN TRIM(paymentmethod) IS NULL THEN 1 ELSE 0 END)
    AS payment_method_defaulted_rows,
  SUM(CASE WHEN TRIM(pickupdate) IS NULL THEN 1 ELSE 0 END)
    AS missing_pickup_dates_retained,
  SUM(CASE WHEN LOWER(TRIM(servicetype)) IN ('wash and fold','dry clean')
      THEN 1 ELSE 0 END) AS service_spelling_rows_normalized,
  SUM(CASE WHEN TRIM(orderid) <> orderid OR TRIM(customerid) <> customerid
      OR TRIM(customername) <> customername OR TRIM(customertype) <> customertype
      OR TRIM(branch) <> branch OR TRIM(district) <> district
      OR TRIM(servicetype) <> servicetype OR TRIM(quantity) <> quantity
      OR TRIM(unitprice) <> unitprice OR TRIM(orderdate) <> orderdate
      OR TRIM(pickupdate) <> pickupdate OR TRIM(paymentmethod) <> paymentmethod
      OR TRIM(revenue) <> revenue OR TRIM(totalexpense) <> totalexpense
      THEN 1 ELSE 0 END) AS rows_with_whitespace_trimmed
FROM raw_laundry_orders_stg;

SELECT COUNT(*) AS revenue_calculation_mismatches
FROM raw_laundry_orders_stg
WHERE UPPER(TRIM(revenue)) <> 'ERROR'
  AND TO_NUMBER(REPLACE(TRIM(revenue), ',', ''))
      <> TO_NUMBER(TRIM(quantity)) * TO_NUMBER(TRIM(unitprice));

SELECT COUNT(*) AS duplicate_order_codes
FROM (
  SELECT TRIM(orderid)
  FROM raw_laundry_orders_stg
  GROUP BY TRIM(orderid)
  HAVING COUNT(*) > 1
);

SELECT service_name, COUNT(*) AS rows_after_standardization
FROM vw_clean_laundry_orders
GROUP BY service_name
ORDER BY service_name;

-- The source has no order status or payment timestamp. Status is derived as
-- COLLECTED when PickupDate exists, otherwise IN_PROGRESS; payment_date uses
-- OrderDate. CustomerType belongs to an order because it varies per customer.
