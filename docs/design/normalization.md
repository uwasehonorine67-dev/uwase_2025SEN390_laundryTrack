# LaundryTrack — Phase IV Normalization and Source Mapping

Student: Uwase Honorine | ID: 20252SEN390  
Course: INSY 8311 — Database Development with PL/SQL

## Dataset and record grain

The source is the synthetic Mr Klean Laundry Business Analytics CSV recorded
in `data/dataset_card.md`. It contains 550 rows and 14
columns. One row represents one customer order with one service line, payment
amount, expense, and optional pickup date. Dates in the loaded source span
2026-01-01 through 2026-10-27.

The Kaggle listing describes a synthetic 1,000-record dataset, while the local
CSV contains 550 rows. Confirm the local file's version or selection method
before claiming that it is the complete published dataset.

## UNF -> 1NF -> 2NF -> 3NF

### Unnormalized form

The source combines customer, branch, order, service, quantity/price, payment,
and expense attributes in each record. It contains text-formatted dates and
numbers, spelling variants, missing optional values, and five `ERROR` revenue
values. It is retained unchanged in the raw CSV and landed as text in
`RAW_LAUNDRY_ORDERS_STG`.

### First normal form

Every staging value is atomic within its source row. The load uses one
`ORDER_ITEMS` record per source order/service row; if a future order has
multiple services, each service becomes a separate row rather than a
comma-separated cell. The `(ORDER_ID, SERVICE_ID)` join is indexed; the
surrogate `ORDER_ITEM_ID` remains the line key.

### Second normal form

Header facts are stored once in `ORDERS`, service catalogue facts in
`SERVICES`, and line quantity/price facts in `ORDER_ITEMS`. This prevents
attributes that depend on only part of the source's conceptual
`(OrderID, ServiceType)` key from being repeated. `UNIT_PRICE_SNAPSHOT` is
deliberately line-level because it records the price actually charged at the
time of the order, rather than depending on the current service catalogue.

### Third normal form

- Customer name and contact details depend on `CUSTOMER_ID` in `CUSTOMERS`.
- Branch name and district depend on `BRANCH_ID` in `BRANCHES`.
- Service name and current price depend on `SERVICE_ID` in `SERVICES`.
- Order date/status/type/pickup/expense depend on `ORDER_ID` in `ORDERS`.
- Payment, collection, status-change, and claim attributes are separate event
  rows keyed by their own surrogate IDs.
- `CUSTOMER_TYPE` remains on `ORDERS`: the source classification is
  transaction-specific and may vary for one customer.
- `TOTAL_EXPENSE` remains on `ORDERS`: the source has one expense value per
  order, not a separately identified expense event.
- Revenue is stored as the payment `AMOUNT`; line revenue is independently
  reproducible from quantity and the unit-price snapshot. Margin is calculated
  in `VW_ORDER_REPORT`, not redundantly stored.
- Archive tables intentionally duplicate event attributes as historical
  snapshots. They are not a second operational source of truth.

## Source mapping and cleaning

| Raw CSV field | Staging column | Final destination | Cleaning / rule |
|---|---|---|---|
| `OrderID` | `ORDERID` | `ORDERS.SOURCE_ORDER_CODE` | Trim, keep unique source identifier; never replace the application `ORDER_ID`. |
| `CustomerID` | `CUSTOMERID` | `CUSTOMERS.CUSTOMER_CODE` | Trim and match before loading the order FK. |
| `CustomerName` | `CUSTOMERNAME` | `CUSTOMERS.FULL_NAME` | Trim; source data is synthetic. |
| `CustomerType` | `CUSTOMERTYPE` | `ORDERS.CUSTOMER_TYPE` | Uppercase/map to allowed values; blank becomes `UNKNOWN`. |
| `Branch` | `BRANCH` | `BRANCHES.BRANCH_NAME`, `ORDERS.BRANCH_ID` | Trim and create one branch row per normalized name. |
| `District` | `DISTRICT` | `BRANCHES.DISTRICT` | Trim and store once per branch. |
| `ServiceType` | `SERVICETYPE` | `SERVICES.SERVICE_NAME`, `ORDER_ITEMS.SERVICE_ID` | Merge `Wash and Fold`/`Wash & Fold` and `Dry Clean`/`Dry Cleaning`; preserve other canonical labels. |
| `Quantity` | `QUANTITY` | `ORDER_ITEMS.QUANTITY` | Convert text to `NUMBER(8)` and enforce `> 0`. |
| `UnitPrice` | `UNITPRICE` | `ORDER_ITEMS.UNIT_PRICE_SNAPSHOT`, `SERVICES.CURRENT_PRICE` | Convert to `NUMBER(10,2)`; snapshot each line; catalogue uses the maximum observed source price. |
| `OrderDate` | `ORDERDATE` | `ORDERS.ORDER_DATE`, `PAYMENTS.PAYMENT_DATE` | Parse `YYYY-MM-DD`; source has no separate payment timestamp. |
| `PickupDate` | `PICKUPDATE` | `ORDERS.PICKUP_DATE`, `COLLECTIONS.COLLECTED_AT` | Parse date; retain blank as null and create no collection for a missing pickup. |
| `PaymentMethod` | `PAYMENTMETHOD` | `PAYMENTS.PAYMENT_METHOD` | Map to `CASH`, `MOBILE_MONEY`, `CARD`, `BANK`, or `UNKNOWN`. |
| `Revenue` | `REVENUE` | `PAYMENTS.AMOUNT` | Remove commas and convert; for `ERROR`, recompute quantity × unit price. |
| `TotalExpense` | `TOTALEXPENSE` | `ORDERS.TOTAL_EXPENSE` | Remove commas, convert, and validate nonnegative. |

`NetProfit` is not a source field; `VW_ORDER_REPORT.GROSS_MARGIN` computes
order-line total minus expense. `CUSTOMER_TYPE` is intentionally not put on
`CUSTOMERS`, because a single customer's imported orders may have different
types.

## Recorded cleaning counts

`database/dml/06_clean.sql` queries the raw staging rows and the cleaned view.
The verified results are 550 staged rows and 550 distinct order codes; 5
recomputed revenue values; 1 defaulted customer type; 1 defaulted payment
method; 57 missing pickup dates retained; 47 service spelling variants
normalized; 0 whitespace changes; 0 revenue mismatches; and 0 duplicate order
codes. See `screenshots/phase4_cleaning.txt`.
