
WHENEVER SQLERROR EXIT SQL.SQLCODE

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

CREATE TABLE raw_laundry_orders_stg (
  orderid VARCHAR2(4000),
  customerid VARCHAR2(4000),
  customername VARCHAR2(4000),
  customertype VARCHAR2(4000),
  branch VARCHAR2(4000),
  district VARCHAR2(4000),
  servicetype VARCHAR2(4000),
  quantity VARCHAR2(4000),
  unitprice VARCHAR2(4000),
  orderdate VARCHAR2(4000),
  pickupdate VARCHAR2(4000),
  paymentmethod VARCHAR2(4000),
  revenue VARCHAR2(4000),
  totalexpense VARCHAR2(4000)
) TABLESPACE laundrytrack_data;

-- From the project root, load with SQL*Loader:
-- sqlldr userid=honorine_admin@b_20252sen390_honorine_lt_db
--   control=database\dml\05_staging_load.ctl
--   log=screenshots\05_staging_load.log
-- Enter the password at the SQL*Loader prompt; never put it in this file.
