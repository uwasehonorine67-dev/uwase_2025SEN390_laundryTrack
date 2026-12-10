
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
CHARACTERSET AL32UTF8
INFILE 'data\raw\LaundryTrack_data_raw_mr_klean_laundry_raw.csv'
APPEND
INTO TABLE raw_laundry_orders_stg
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  orderid CHAR(4000),
  customerid CHAR(4000),
  customername CHAR(4000),
  customertype CHAR(4000),
  branch CHAR(4000),
  district CHAR(4000),
  servicetype CHAR(4000),
  quantity CHAR(4000),
  unitprice CHAR(4000),
  orderdate CHAR(4000),
  pickupdate CHAR(4000),
  paymentmethod CHAR(4000),
  revenue CHAR(4000),
  totalexpense CHAR(4000)
)
