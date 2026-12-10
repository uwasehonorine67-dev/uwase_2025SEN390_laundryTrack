# LaundryTrack Phase IV — Physical Data Dictionary

Student: Uwase Honorine | Student ID: 20252SEN390 | Group: B  
Project: LaundryTrack | Database: Oracle 21c | PDB: `B_20252SEN390_HONORINE_LT_DB`

The original application table names are preserved. Phase IV is an additive
migration: `BRANCHES`, source-identification columns, archive snapshots, and a
text-only staging table were added without renaming existing tables.

## Design and normalization decisions

- **CUSTOMERS** stores customer identity and optional contact data. The source
  has synthetic customer codes but no phone numbers, so `PHONE` is nullable.
- **BRANCHES** separates branch name and district from order rows. The
  case-insensitive unique index prevents duplicate branch names with different
  capitalization.
- **ORDERS** stores one order header. `CUSTOMER_TYPE` belongs here rather than
  on `CUSTOMERS`, because the source can vary a customer's type by order.
  `TOTAL_EXPENSE` is also an order-level source value.
- **SERVICES** stores the service catalogue; **ORDER_ITEMS** resolves the
  order/service many-to-many relationship and keeps the agreed price snapshot.
  Revenue is therefore reproducible as quantity times the captured unit price.
- **PAYMENTS**, **COLLECTIONS**, **ORDER_STATUS_HISTORY**, and **DAMAGE_CLAIMS**
  represent separate events with their own keys and lifecycles. This removes
  repeating groups and keeps optional/multiple events out of the order row.
- **ORDER_ARCHIVE** and its child tables preserve archived order snapshots.
  The archive deliberately has no FK to current customers or branches, so a
  historical record does not depend on retaining a live master row. Branch
  text and district are snapshotted for the same reason.
- **RAW_LAUNDRY_ORDERS_STG** is an unnormalized landing table by design. Every
  input column stays text and nullable so SQL*Loader can retain all source
  rows before conversion and validation.

The operational tables are in 3NF: each non-key attribute describes its table's
key, and there are no repeating groups or partial/transitive dependencies.
`ORDER_ITEMS` is the junction/event table, and archive tables are intentional
historical copies rather than operational update anomalies.

| Table | Purpose | Normalization and design rationale |
|---|---|---|
| `CUSTOMERS` | One row per customer and optional contact details. | Customer attributes depend on `CUSTOMER_ID`; source identity is stored separately as a unique code. |
| `BRANCHES` | Branch name and district lookup. | Stores each branch/district once instead of repeating those descriptive values on every order. |
| `SERVICES` | Current service catalogue and active state. | Service descriptions and current prices depend on `SERVICE_ID`; order-specific historical prices are kept out of this table. |
| `ORDERS` | One order header and its order-time facts. | Customer/branch references are keys; `CUSTOMER_TYPE` and `TOTAL_EXPENSE` remain here because they vary by order, not by customer or branch. |
| `ORDER_ITEMS` | Resolves the order/service many-to-many relationship and records line quantity/price. | Junction table removes the repeating service group from orders; the price snapshot depends on the order-line key. |
| `PAYMENTS` | One row per payment event. | Separates potentially repeated payments from the order header; payment attributes depend on `PAYMENT_ID`. |
| `COLLECTIONS` | Optional pickup/handover event, at most one per order. | Separates event details from the order; the unique order FK enforces the one-to-zero-or-one relationship. |
| `ORDER_STATUS_HISTORY` | One row per status transition. | Keeps the repeating audit-event group out of `ORDERS`; transition attributes depend on `HISTORY_ID`. |
| `DAMAGE_CLAIMS` | One row per damage/compensation claim. | Stores claim lifecycle facts independently of orders, so multiple claims do not create repeating order columns. |
| `ORDER_ARCHIVE` | Historical snapshot of an archived order. | Snapshot attributes depend on `ARCHIVE_ID`; no live customer/branch FK is used so later master-data changes cannot invalidate history. |
| `ORDER_ARCHIVE_ITEMS` | Historical order-line snapshots. | Separate child rows preserve multiple lines; each line's snapshot attributes depend on its retained `ORDER_ITEM_ID`. |
| `ORDER_ARCHIVE_PAYMENTS` | Historical payment-event snapshots. | Separates repeated payments from the archived order header; payment facts depend on the retained `PAYMENT_ID`. |
| `ORDER_ARCHIVE_COLLECTIONS` | Historical pickup-event snapshots. | Keeps the optional handover event separate from the archived order; attributes depend on `COLLECTION_ID`. |
| `ORDER_ARCHIVE_STATUS_HISTORY` | Historical status-transition snapshots. | Keeps repeated audit events in child rows keyed by `HISTORY_ID`, rather than repeating status columns in the archive header. |
| `ORDER_ARCHIVE_DAMAGE_CLAIMS` | Historical claim snapshots. | Keeps each claim and its lifecycle facts in a separately keyed row; it does not depend on the current live claim row. |
| `RAW_LAUNDRY_ORDERS_STG` | Permissive raw-file landing table. | Intentionally not normalized: it preserves one raw source row in text columns before conversion/validation; cleaned values are mapped into the 3NF operational tables. |

## Column dictionary

### CUSTOMERS — customer master

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `CUSTOMER_ID` | `NUMBER` identity | No | `PK_CUSTOMERS`; identity | Stable surrogate key used by order rows; source codes are retained separately. |
| `FULL_NAME` | `VARCHAR2(120)` | No | `NN_CUSTOMERS_FULL_NAME` | Anonymized customer display name used by operational reports. |
| `PHONE` | `VARCHAR2(25)` | Yes | `UQ_CUSTOMERS_PHONE` | Optional contact detail; nullable because the imported data contains no phone numbers. |
| `EMAIL` | `VARCHAR2(254)` | Yes | — | Optional contact channel; not required for an order. |
| `CREATED_AT` | `TIMESTAMP(6)` | No | `NN_CUSTOMERS_CREATED_AT`; default `SYSTIMESTAMP` | Records when the customer row was created. |
| `CUSTOMER_CODE` | `VARCHAR2(30)` | Yes | `UQ_CUSTOMERS_CUSTOMER_CODE` | Unique source identifier; nullable for pre-existing application customers. |

### BRANCHES — branch and district lookup

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `BRANCH_ID` | `NUMBER` identity | No | `PK_BRANCHES`; `NN_BRANCHES_BRANCH_ID` | Surrogate key referenced by orders. |
| `BRANCH_NAME` | `VARCHAR2(100)` | No | `UQ_BRANCHES_BRANCH_NAME`; `NN_BRANCHES_BRANCH_NAME`; unique index on `UPPER(BRANCH_NAME)` | Canonical branch name; exact and case-insensitive uniqueness prevent duplicate locations. |
| `DISTRICT` | `VARCHAR2(80)` | No | `NN_BRANCHES_DISTRICT` | District is stored once per branch rather than repeated per order. |

### SERVICES — service catalogue

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `SERVICE_ID` | `NUMBER` identity | No | `PK_SERVICES` | Surrogate key referenced by order lines. |
| `SERVICE_NAME` | `VARCHAR2(80)` | No | `UQ_SERVICES_SERVICE_NAME`; `NN_SERVICES_SERVICE_NAME` | Canonical service label after spelling variants are standardized. |
| `DESCRIPTION` | `VARCHAR2(500)` | Yes | — | Optional operational explanation of the service. |
| `CURRENT_PRICE` | `NUMBER(10,2)` | No | `CK_SERVICES_CURRENT_PRICE` (`>= 0`); `NN_SERVICES_CURRENT_PRICE` | Current catalogue price; historical order pricing remains in `ORDER_ITEMS`. |
| `ACTIVE` | `CHAR(1)` | No | default `'Y'`; `CK_SERVICES_ACTIVE` (`Y`/`N`); `NN_SERVICES_ACTIVE` | Allows a service to be retired without deleting historical order lines. |

### ORDERS — order header

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `ORDER_ID` | `NUMBER` identity | No | `PK_ORDERS` | Stable application surrogate key. |
| `CUSTOMER_ID` | `NUMBER` | No | `FK_ORDERS_CUSTOMERS` -> `CUSTOMERS`; `NN_ORDERS_CUSTOMER_ID` | Every order belongs to one customer; parent deletion is restricted. |
| `ORDER_DATE` | `TIMESTAMP(6)` | No | default `SYSTIMESTAMP`; `NN_ORDERS_ORDER_DATE`; `CK_ORDERS_PICKUP_DATE` | Order creation time; also anchors the pickup-date validation rule. |
| `DUE_DATE` | `DATE` | Yes | — | Optional promised completion date. |
| `ORDER_STATUS` | `VARCHAR2(20)` | No | default `'RECEIVED'`; `CK_ORDERS_ORDER_STATUS`; `NN_ORDERS_ORDER_STATUS` | Controlled lifecycle state. |
| `NOTES` | `VARCHAR2(1000)` | Yes | — | Optional order-specific instructions. |
| `CREATED_BY` | `VARCHAR2(128)` | Yes | default `USER` | Captures the creating database user when omitted. |
| `CREATED_AT` | `TIMESTAMP(6)` | No | default `SYSTIMESTAMP`; `NN_ORDERS_CREATED_AT` | Audit timestamp independent of the source order date. |
| `SOURCE_ORDER_CODE` | `VARCHAR2(30)` | Yes | `UQ_ORDERS_SOURCE_ORDER_CODE` | Nullable unique source key makes the 550-row import repeatable without replacing application IDs. |
| `BRANCH_ID` | `NUMBER` | Yes | `FK_ORDERS_BRANCHES` -> `BRANCHES`, `ON DELETE SET NULL` | Optional current branch association; order remains if a branch is retired. |
| `PICKUP_DATE` | `DATE` | Yes | `CK_ORDERS_PICKUP_DATE` | Nullable because active/uncollected source orders have no pickup date; cannot precede order date. |
| `CUSTOMER_TYPE` | `VARCHAR2(20)` | No | default `'UNKNOWN'`; `CK_ORDERS_CUSTOMER_TYPE`; `NN_ORDERS_CUSTOMER_TYPE` | Order-time customer classification, allowed to vary across one customer's orders. |
| `TOTAL_EXPENSE` | `NUMBER(10,2)` | No | default `0`; `CK_ORDERS_TOTAL_EXPENSE`; `NN_ORDERS_TOTAL_EXPENSE` | Nonnegative source expense for this order, used by margin reports. |

### ORDER_ITEMS — order/service junction and price snapshot

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `ORDER_ITEM_ID` | `NUMBER` identity | No | `PK_ORDER_ITEMS` | Surrogate key for one order line. |
| `ORDER_ID` | `NUMBER` | No | `FK_ORDER_ITEMS_ORDERS` -> `ORDERS`, `NO ACTION`; `NN_ORDER_ITEMS_ORDER_ID` | Links a line to an order; deletion is restricted to protect active sales history. |
| `SERVICE_ID` | `NUMBER` | No | `FK_ORDER_ITEMS_SERVICES` -> `SERVICES`, `NO ACTION`; `NN_ORDER_ITEMS_SERVICE_ID` | Identifies the selected service without duplicating service text. |
| `QUANTITY` | `NUMBER(8)` | No | default `1`; `CK_ORDER_ITEMS_QUANTITY` (`> 0`); `NN_ORDER_ITEMS_QUANTITY` | Positive count/weight for the service line. |
| `UNIT_PRICE_SNAPSHOT` | `NUMBER(10,2)` | No | `CK_ORDER_ITEMS_UNIT_PRICE_SNAPSHOT` (`>= 0`); `NN_ORDER_ITEMS_UNIT_PRICE_SNAP` | Captures the agreed unit price even if the catalogue price later changes. |

### PAYMENTS — payment events

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `PAYMENT_ID` | `NUMBER` identity | No | `PK_PAYMENTS` | Surrogate key for each payment event. |
| `ORDER_ID` | `NUMBER` | No | `FK_PAYMENTS_ORDERS` -> `ORDERS`, `NO ACTION`; `NN_PAYMENTS_ORDER_ID` | Preserves order/payment integrity; partial payments remain possible. |
| `PAYMENT_DATE` | `TIMESTAMP(6)` | No | default `SYSTIMESTAMP`; `NN_PAYMENTS_PAYMENT_DATE` | Payment event time; imported rows use source `OrderDate` because no payment timestamp exists. |
| `AMOUNT` | `NUMBER(10,2)` | No | `CK_PAYMENTS_AMOUNT` (`> 0`); `NN_PAYMENTS_AMOUNT` | Positive payment/revenue amount. |
| `PAYMENT_METHOD` | `VARCHAR2(20)` | No | `CK_PAYMENTS_PAYMENT_METHOD`; `NN_PAYMENTS_PAYMENT_METHOD` | Standardized to `CASH`, `MOBILE_MONEY`, `CARD`, `BANK`, or `UNKNOWN`. |
| `REFERENCE` | `VARCHAR2(100)` | Yes | — | Stores the source order code for import reconciliation; not unique for all application payments. |

### COLLECTIONS — pickup events

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `COLLECTION_ID` | `NUMBER` identity | No | `PK_COLLECTIONS` | Surrogate key for a handover event. |
| `ORDER_ID` | `NUMBER` | No | `FK_COLLECTIONS_ORDERS` -> `ORDERS`, `NO ACTION`; `UQ_COLLECTIONS_ORDER_ID`; `NN_COLLECTIONS_ORDER_ID` | Enforces at most one collection record per order. |
| `COLLECTED_AT` | `TIMESTAMP(6)` | No | default `SYSTIMESTAMP`; `NN_COLLECTIONS_COLLECTED_AT` | Actual handover time; imported rows use source pickup date. |
| `COLLECTED_BY` | `VARCHAR2(128)` | Yes | default `USER` | Optional staff/database-user attribution. |
| `COLLECTION_NOTES` | `VARCHAR2(500)` | Yes | — | Optional handover notes. |

### ORDER_STATUS_HISTORY — status events

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `HISTORY_ID` | `NUMBER` identity | No | `PK_ORDER_STATUS_HISTORY` | Surrogate key for a status transition. |
| `ORDER_ID` | `NUMBER` | No | `FK_ORDER_STATUS_HISTORY_ORDERS` -> `ORDERS`, `NO ACTION`; `NN_OSH_ORDER_ID` | Associates each event with its order and prevents deleting referenced history. |
| `OLD_STATUS` | `VARCHAR2(20)` | Yes | — | Previous status; null for an initial status event. |
| `NEW_STATUS` | `VARCHAR2(20)` | No | `NN_OSH_NEW_STATUS` | Status reached by the event. |
| `CHANGED_AT` | `TIMESTAMP(6)` | No | default `SYSTIMESTAMP`; `NN_OSH_CHANGED_AT` | Timestamp for ordering/auditing status transitions. |
| `REMARKS` | `VARCHAR2(500)` | Yes | — | Optional explanation of the transition. |

### DAMAGE_CLAIMS — damage/compensation events

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `CLAIM_ID` | `NUMBER` identity | No | `PK_DAMAGE_CLAIMS` | Surrogate claim identifier. |
| `ORDER_ID` | `NUMBER` | No | `FK_DAMAGE_CLAIMS_ORDERS` -> `ORDERS`, `NO ACTION`; `NN_CLAIMS_ORDER_ID` | Keeps each claim attached to an existing order. |
| `ITEM_DESCRIPTION` | `VARCHAR2(500)` | No | `NN_CLAIMS_ITEM_DESCRIPTION` | Identifies the garment/item involved. |
| `CLAIM_DETAILS` | `VARCHAR2(1000)` | No | `NN_CLAIMS_CLAIM_DETAILS` | Required claim narrative. |
| `COMPENSATION_AMOUNT` | `NUMBER(10,2)` | No | default `0`; `CK_DAMAGE_CLAIMS_COMPENSATION_AMOUNT` (`>= 0`); `NN_CLAIMS_COMP_AMOUNT` | Nonnegative compensation decision. |
| `CLAIM_STATUS` | `VARCHAR2(20)` | No | default `'OPEN'`; `CK_DAMAGE_CLAIMS_CLAIM_STATUS`; `NN_CLAIMS_CLAIM_STATUS` | Restricted to `OPEN`, `RESOLVED`, or `REJECTED`. |
| `CREATED_AT` | `TIMESTAMP(6)` | No | default `SYSTIMESTAMP`; `NN_CLAIMS_CREATED_AT` | Claim creation timestamp. |
| `RESOLVED_AT` | `TIMESTAMP(6)` | Yes | — | Set only when the claim is resolved. |
| `NOTES` | `VARCHAR2(1000)` | Yes | — | Optional staff notes. |

### ORDER_ARCHIVE — immutable order snapshot

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `ARCHIVE_ID` | `NUMBER` identity | No | `PK_ORDER_ARCHIVE` | Surrogate key for the archive record. |
| `ORIGINAL_ORDER_ID` | `NUMBER` | No | `UQ_ORDER_ARCHIVE_ORIGINAL_ORDER_ID`; `NN_ORDER_ARCHIVE_ORIG_ORDER_ID` | Unique original key; used by archived child tables without depending on live `ORDERS`. |
| `CUSTOMER_ID` | `NUMBER` | No | `NN_ORDER_ARCHIVE_CUSTOMER_ID`; intentionally no FK | Historical customer identifier retained even if the live customer record changes. |
| `ORDER_DATE` | `TIMESTAMP(6)` | No | `NN_ORDER_ARCHIVE_ORDER_DATE`; `CK_ORDER_ARCHIVE_PICKUP_DATE` | Original order timestamp and date-check anchor. |
| `DUE_DATE` | `DATE` | Yes | — | Optional promised date snapshot. |
| `ORDER_STATUS` | `VARCHAR2(20)` | No | `NN_ORDER_ARCHIVE_ORDER_STATUS`; `CK_ORDER_ARCHIVE_ORDER_STATUS` | Validated lifecycle status snapshot. |
| `NOTES` | `VARCHAR2(1000)` | Yes | — | Order notes retained for the historical record. |
| `ARCHIVED_AT` | `TIMESTAMP(6)` | No | default `SYSTIMESTAMP`; `NN_ORDER_ARCHIVE_ARCHIVED_AT` | Time the live order was archived. |
| `SOURCE_ORDER_CODE` | `VARCHAR2(30)` | Yes | — | Preserves the import/business identifier. |
| `BRANCH_ID` | `NUMBER` | Yes | — | Historical branch key; no FK so branch removal cannot invalidate history. |
| `BRANCH_NAME_SNAPSHOT` | `VARCHAR2(100)` | Yes | — | Branch label as it existed when the order was archived. |
| `DISTRICT_SNAPSHOT` | `VARCHAR2(80)` | Yes | — | District label retained independently of the live branch master. |
| `PICKUP_DATE` | `DATE` | Yes | `CK_ORDER_ARCHIVE_PICKUP_DATE` | Pickup snapshot; if present, must not precede the order date. |
| `CUSTOMER_TYPE` | `VARCHAR2(20)` | No | default `'UNKNOWN'`; `NN_ORDER_ARCHIVE_CUSTOMER_TYPE`; `CK_ORDER_ARCHIVE_CUSTOMER_TYPE` | Order-time customer type snapshot. |
| `TOTAL_EXPENSE` | `NUMBER(10,2)` | No | default `0`; `NN_ORDER_ARCHIVE_TOTAL_EXPENSE`; `CK_ORDER_ARCHIVE_TOTAL_EXPENSE` | Nonnegative expense snapshot for historical margin reporting. |

### ORDER_ARCHIVE_ITEMS — archived order lines

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `ORDER_ITEM_ID` | `NUMBER` | No | `PK_ORDER_ARCHIVE_ITEMS`; `NN_OAI_ORDER_ITEM_ID` | Original line key retained in the snapshot. |
| `ORDER_ID` | `NUMBER` | No | `FK_ORDER_ARCHIVE_ITEMS_ORDER_ARCHIVE` -> `ORDER_ARCHIVE.ORIGINAL_ORDER_ID`, `CASCADE`; `NN_OAI_ORDER_ID` | Links the archived line to its archive parent. |
| `SERVICE_ID` | `NUMBER` | No | `NN_OAI_SERVICE_ID`; historical key, no live-service FK | Retains the service key without requiring the current catalogue row. |
| `QUANTITY` | `NUMBER(8)` | No | `CK_ORDER_ARCHIVE_ITEMS_QUANTITY` (`> 0`); `NN_OAI_QUANTITY` | Positive original line quantity. |
| `UNIT_PRICE_SNAPSHOT` | `NUMBER(10,2)` | No | `CK_ORDER_ARCHIVE_ITEMS_UNIT_PRICE_SNAPSHOT` (`>= 0`); `NN_OAI_UNIT_PRICE_SNAPSHOT` | Original price used to preserve archived revenue. |

### ORDER_ARCHIVE_PAYMENTS — archived payment events

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `PAYMENT_ID` | `NUMBER` | No | `PK_ORDER_ARCHIVE_PAYMENTS`; `NN_OAP_PAYMENT_ID` | Original payment key. |
| `ORDER_ID` | `NUMBER` | No | `FK_ORDER_ARCHIVE_PAYMENTS_ORDER_ARCHIVE` -> `ORDER_ARCHIVE.ORIGINAL_ORDER_ID`, `CASCADE`; `NN_OAP_ORDER_ID` | Associates the payment snapshot with its archive parent. |
| `PAYMENT_DATE` | `TIMESTAMP(6)` | No | `NN_OAP_PAYMENT_DATE` | Original event timestamp. |
| `AMOUNT` | `NUMBER(10,2)` | No | `CK_ORDER_ARCHIVE_PAYMENTS_AMOUNT` (`> 0`); `NN_OAP_AMOUNT` | Positive archived payment amount. |
| `PAYMENT_METHOD` | `VARCHAR2(20)` | No | `CK_ORDER_ARCHIVE_PAYMENTS_PAYMENT_METHOD`; `NN_OAP_PAYMENT_METHOD` | Preserves the standardized payment channel. |
| `REFERENCE` | `VARCHAR2(100)` | Yes | — | Optional source/payment reference. |

### ORDER_ARCHIVE_COLLECTIONS — archived pickup events

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `COLLECTION_ID` | `NUMBER` | No | `PK_ORDER_ARCHIVE_COLLECTIONS`; `NN_OAC_COLLECTION_ID` | Original collection key. |
| `ORDER_ID` | `NUMBER` | No | `FK_ORDER_ARCHIVE_COLLECTIONS_ORDER_ARCHIVE` -> `ORDER_ARCHIVE.ORIGINAL_ORDER_ID`, `CASCADE`; `NN_OAC_ORDER_ID` | Associates collection snapshot with its archive parent. |
| `COLLECTED_AT` | `TIMESTAMP(6)` | No | `NN_OAC_COLLECTED_AT` | Original handover timestamp. |
| `COLLECTED_BY` | `VARCHAR2(128)` | Yes | — | Optional collector snapshot. |
| `COLLECTION_NOTES` | `VARCHAR2(500)` | Yes | — | Optional handover notes snapshot. |

### ORDER_ARCHIVE_STATUS_HISTORY — archived status events

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `HISTORY_ID` | `NUMBER` | No | `PK_ORDER_ARCHIVE_STATUS_HISTORY`; `NN_OASH_HISTORY_ID` | Original status-event key. |
| `ORDER_ID` | `NUMBER` | No | `FK_ORDER_ARCHIVE_STATUS_HISTORY_ORDER_ARCHIVE` -> `ORDER_ARCHIVE.ORIGINAL_ORDER_ID`, `CASCADE`; `NN_OASH_ORDER_ID` | Links the event to its archive parent. |
| `OLD_STATUS` | `VARCHAR2(20)` | Yes | — | Previous status snapshot. |
| `NEW_STATUS` | `VARCHAR2(20)` | No | `NN_OASH_NEW_STATUS` | Resulting status snapshot. |
| `CHANGED_AT` | `TIMESTAMP(6)` | No | `NN_OASH_CHANGED_AT` | Original event timestamp. |
| `REMARKS` | `VARCHAR2(500)` | Yes | — | Optional transition explanation. |

### ORDER_ARCHIVE_DAMAGE_CLAIMS — archived claim events

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `CLAIM_ID` | `NUMBER` | No | `PK_ORDER_ARCHIVE_DAMAGE_CLAIMS`; `NN_OADC_CLAIM_ID` | Original claim key. |
| `ORDER_ID` | `NUMBER` | No | `FK_ORDER_ARCHIVE_DAMAGE_CLAIMS_ORDER_ARCHIVE` -> `ORDER_ARCHIVE.ORIGINAL_ORDER_ID`, `CASCADE`; `NN_OADC_ORDER_ID` | Links the claim snapshot to its archived order. |
| `ITEM_DESCRIPTION` | `VARCHAR2(500)` | No | `NN_OADC_ITEM_DESCRIPTION` | Original item description. |
| `CLAIM_DETAILS` | `VARCHAR2(1000)` | No | `NN_OADC_CLAIM_DETAILS` | Claim narrative snapshot. |
| `COMPENSATION_AMOUNT` | `NUMBER(10,2)` | No | `CK_ORDER_ARCHIVE_DAMAGE_CLAIMS_COMPENSATION_AMOUNT` (`>= 0`); `NN_OADC_COMP_AMOUNT` | Nonnegative historical compensation. |
| `CLAIM_STATUS` | `VARCHAR2(20)` | No | `CK_ORDER_ARCHIVE_DAMAGE_CLAIMS_CLAIM_STATUS`; `NN_OADC_CLAIM_STATUS` | Restricted historical claim state. |
| `CREATED_AT` | `TIMESTAMP(6)` | No | `NN_OADC_CREATED_AT` | Original claim creation time. |
| `RESOLVED_AT` | `TIMESTAMP(6)` | Yes | — | Optional resolution timestamp snapshot. |
| `NOTES` | `VARCHAR2(1000)` | Yes | — | Optional claim notes snapshot. |

### RAW_LAUNDRY_ORDERS_STG — permissive text-only landing table

All columns are `VARCHAR2(4000) NULL`, without keys or checks, so malformed
values remain available for validation rather than being rejected by SQL*Loader.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---:|---|---|
| `ORDERID` | `VARCHAR2(4000)` | Yes | — | Raw source order code; later trimmed and uniquely reconciled to `ORDERS.SOURCE_ORDER_CODE`. |
| `CUSTOMERID` | `VARCHAR2(4000)` | Yes | — | Raw customer code; later matched to `CUSTOMERS.CUSTOMER_CODE`. |
| `CUSTOMERNAME` | `VARCHAR2(4000)` | Yes | — | Raw synthetic customer label. |
| `CUSTOMERTYPE` | `VARCHAR2(4000)` | Yes | — | Raw order-time classification; standardized to the allowed order values. |
| `BRANCH` | `VARCHAR2(4000)` | Yes | — | Raw branch label; trimmed and used to populate `BRANCHES`. |
| `DISTRICT` | `VARCHAR2(4000)` | Yes | — | Raw district; stored once per normalized branch. |
| `SERVICETYPE` | `VARCHAR2(4000)` | Yes | — | Raw service spelling; standardized before matching `SERVICES`. |
| `QUANTITY` | `VARCHAR2(4000)` | Yes | — | Raw numeric quantity; converted and checked before loading. |
| `UNITPRICE` | `VARCHAR2(4000)` | Yes | — | Raw unit price; converted to `NUMBER(10,2)`. |
| `ORDERDATE` | `VARCHAR2(4000)` | Yes | — | Raw date text; parsed with `YYYY-MM-DD`. |
| `PICKUPDATE` | `VARCHAR2(4000)` | Yes | — | Raw optional pickup date; blank values are retained as null. |
| `PAYMENTMETHOD` | `VARCHAR2(4000)` | Yes | — | Raw method; mapped to the controlled payment values. |
| `REVENUE` | `VARCHAR2(4000)` | Yes | — | Raw revenue text; commas are removed and `ERROR` values are recalculated. |
| `TOTALEXPENSE` | `VARCHAR2(4000)` | Yes | — | Raw order expense; converted to `NUMBER(10,2)` and checked nonnegative. |

## Foreign-key delete/update decision table

| FK name | Child table | Parent table | Rule | What happens to child rows | Why this rule |
|---|---|---|---|---|---|
| `FK_ORDERS_CUSTOMERS` | `ORDERS` | `CUSTOMERS` | NO ACTION | Customer deletion is rejected while orders reference it. | Retain customer/order history and prevent orphaned sales. |
| `FK_ORDERS_BRANCHES` | `ORDERS` | `BRANCHES` | ON DELETE SET NULL | Existing orders remain and `BRANCH_ID` becomes null. | A branch can close without deleting its orders; the FK is nullable. |
| `FK_ORDER_ITEMS_ORDERS` | `ORDER_ITEMS` | `ORDERS` | NO ACTION | Order deletion is rejected while sales lines exist. | Protect active order history; archive explicitly before any permitted cleanup. |
| `FK_ORDER_ITEMS_SERVICES` | `ORDER_ITEMS` | `SERVICES` | NO ACTION | Service deletion is rejected while order lines use it. | Retire services with `ACTIVE='N'`; retain historical service references. |
| `FK_PAYMENTS_ORDERS` | `PAYMENTS` | `ORDERS` | NO ACTION | Order deletion is rejected while payments exist. | Preserve financial history. |
| `FK_COLLECTIONS_ORDERS` | `COLLECTIONS` | `ORDERS` | NO ACTION | Order deletion is rejected while collection data exists. | Preserve handover evidence. |
| `FK_ORDER_STATUS_HISTORY_ORDERS` | `ORDER_STATUS_HISTORY` | `ORDERS` | NO ACTION | Order deletion is rejected while status events exist. | Preserve the audit trail. |
| `FK_DAMAGE_CLAIMS_ORDERS` | `DAMAGE_CLAIMS` | `ORDERS` | NO ACTION | Order deletion is rejected while claims exist. | Preserve claims and compensation decisions. |
| `FK_ORDER_ARCHIVE_ITEMS_ORDER_ARCHIVE` | `ORDER_ARCHIVE_ITEMS` | `ORDER_ARCHIVE` | ON DELETE CASCADE | Archived lines are removed only when their archive parent is explicitly deleted. | Keep an archive parent and its detail rows consistent. |
| `FK_ORDER_ARCHIVE_PAYMENTS_ORDER_ARCHIVE` | `ORDER_ARCHIVE_PAYMENTS` | `ORDER_ARCHIVE` | ON DELETE CASCADE | Archived payments are removed with an explicitly deleted archive parent. | Keep archived payment snapshots attached to their parent. |
| `FK_ORDER_ARCHIVE_COLLECTIONS_ORDER_ARCHIVE` | `ORDER_ARCHIVE_COLLECTIONS` | `ORDER_ARCHIVE` | ON DELETE CASCADE | Archived collection rows are removed with their archive parent. | Keep archived handover snapshots consistent. |
| `FK_ORDER_ARCHIVE_STATUS_HISTORY_ORDER_ARCHIVE` | `ORDER_ARCHIVE_STATUS_HISTORY` | `ORDER_ARCHIVE` | ON DELETE CASCADE | Archived status events are removed with their archive parent. | Keep the snapshot's audit events together. |
| `FK_ORDER_ARCHIVE_DAMAGE_CLAIMS_ORDER_ARCHIVE` | `ORDER_ARCHIVE_DAMAGE_CLAIMS` | `ORDER_ARCHIVE` | ON DELETE CASCADE | Archived claims are removed with their archive parent. | Keep archived claims attached to the same snapshot. |

### Oracle referential-action behavior

| Rule | Oracle support | What happens to child rows when the parent changes | When and why to apply it |
|---|---|---|---|
| `ON DELETE CASCADE` | Supported | Deleting a parent automatically deletes every referencing child row. | Use only when child rows have no independent value outside that parent, as with the archived detail snapshots. |
| `ON DELETE SET NULL` | Supported when the FK column is nullable | Deleting a parent keeps each child row but sets its FK column to `NULL`. | Use for optional associations whose child history must remain, such as orders when a branch closes. |
| `NO ACTION` / `RESTRICT` | Oracle supports `NO ACTION` (the default); `RESTRICT` is not Oracle syntax. | Deleting a referenced parent is rejected until dependent child rows are removed or reassigned. | Use to protect financial, order, claim, and audit history from accidental deletion. |
| `ON UPDATE CASCADE` | Not supported in Oracle | Oracle does not cascade a changed parent key; with referencing children, the key update is rejected by the FK. | Do not rely on this rule. Keep surrogate keys immutable; if migration is unavoidable, move child references transactionally before removing the old parent. |

Oracle does not support `ON UPDATE CASCADE`, so an update to a referenced
primary key is rejected by its enabled foreign keys. Surrogate identifiers are
therefore treated as immutable; ordinary edits change descriptive columns.
If migration is unavoidable, insert the replacement parent, move child FKs in
one transaction, verify counts and referential integrity, then remove the old
parent and commit; roll back if any check fails.

## Indexes and justification

All 16 Phase IV application tables are stored in the Phase III data tablespace
`LAUNDRYTRACK_DATA`. All Phase IV indexes are stored in `LAUNDRYTRACK_IDX`.
Every FK has a leading index column. The composite indexes are
`IDX_ORDERS_BRANCH_ORDER_DATE` and
`IDX_ORDER_ITEMS_ORDER_SERVICE`; the unique function-based index is
`UQ_BRANCHES_NAME_UPPER` on `UPPER(BRANCH_NAME)`.

| Index | Purpose |
|---|---|
| `IDX_CUSTOMERS_CUSTOMER_ID`, `IDX_ORDERS_ORDER_ID`, `IDX_SERVICES_SERVICE_ID`, `IDX_ORDER_ITEMS_ORDER_ITEM_ID`, `IDX_PAYMENTS_PAYMENT_ID`, `IDX_COLLECTIONS_COLLECTION_ID`, `IDX_ORDER_STATUS_HISTORY_HISTORY_ID`, `IDX_DAMAGE_CLAIMS_CLAIM_ID`, `IDX_ORDER_ARCHIVE_ARCHIVE_ID`, `IDX_ORDER_ARCHIVE_ITEMS_ORDER_ITEM_ID`, `IDX_ORDER_ARCHIVE_PAYMENTS_PAYMENT_ID`, `IDX_ORDER_ARCHIVE_COLLECTIONS_COLLECTION_ID`, `IDX_ORDER_ARCHIVE_STATUS_HISTORY_HISTORY_ID`, `IDX_ORDER_ARCHIVE_DAMAGE_CLAIMS_CLAIM_ID`, `IDX_BRANCHES_BRANCH_ID` | Primary-key lookup and uniqueness enforcement. |
| `UQ_CUSTOMERS_PHONE`, `IDX_CUSTOMERS_CUSTOMER_CODE`, `UQ_SERVICES_SERVICE_NAME`, `UQ_COLLECTIONS_ORDER_ID`, `IDX_BRANCHES_BRANCH_NAME`, `IDX_ORDER_ARCHIVE_ORIGINAL_ORDER_ID`, `IDX_ORDERS_SOURCE_ORDER_CODE` | Enforce candidate-key uniqueness and support source/order lookups. |
| `IDX_ORDERS_CUSTOMER_ID` | Supports the customer FK, customer order joins, and customer-filtered history. |
| `IDX_ORDERS_BRANCH_ORDER_DATE` | Leading `BRANCH_ID` supports its FK; the second column supports branch/date filtering and ordering. |
| `IDX_ORDERS_STATUS_ORDER_DATE` | Supports status queues ordered or filtered by order date. |
| `IDX_ORDER_ITEMS_ORDER_SERVICE` | Leading `ORDER_ID` supports its FK; the second column supports line joins by service. |
| `IDX_ORDER_ITEMS_SERVICE_ID` | Supports service FK checks and service-based reporting. |
| `IDX_PAYMENTS_ORDER_ID`, `UQ_COLLECTIONS_ORDER_ID`, `IDX_ORDER_STATUS_HISTORY_ORDER_ID`, `IDX_DAMAGE_CLAIMS_ORDER_ID` | Support each live child FK and order-level event joins. |
| `IDX_ORDER_ARCHIVE_CUSTOMER_ID` | Supports archive lookups by the retained historical customer identifier; it is not an FK. |
| `IDX_ORDER_ARCHIVE_ITEMS_ORDER_ID`, `IDX_ORDER_ARCHIVE_PAYMENTS_ORDER_ID`, `IDX_ORDER_ARCHIVE_COLLECTIONS_ORDER_ID`, `IDX_ORDER_ARCHIVE_STATUS_HISTORY_ORDER_ID`, `IDX_ORDER_ARCHIVE_DAMAGE_CLAIMS_ORDER_ID` | Support archived child joins and cascade checks by archived order key. |
| `IDX_BRANCHES_BRANCH_NAME` | Supports exact branch-name lookups and the branch FK's report subquery. |
| `UQ_BRANCHES_NAME_UPPER` | Enforces case-insensitive branch-name uniqueness. |

The comparison query in `queries/index_plan_comparison.sql` used the real
`Remera Hub` branch and 2026 source date range. Before indexing, Oracle showed
`TABLE ACCESS FULL ORDERS`; after indexing, it showed
`INDEX RANGE SCAN IDX_ORDERS_BRANCH_ORDER_DATE`. Captured plans are in
`screenshots/phase4_plan_before.txt` and `screenshots/phase4_plan_after.txt`.

## Views

| View | Purpose |
|---|---|
| `VW_CLEAN_LAUNDRY_ORDERS` | Trims, type-converts and standardizes staged values; flags defaults and recomputed revenue. |
| `VW_ORDER_REPORT` | Joins customers, branches, orders and pre-aggregated item/payment/collection totals into one report row per order. |
| `VW_DAILY_SUMMARY` | Groups order revenue, payments, expenses and margin by day and branch. |
| `VW_BRANCH_READONLY` | Protects branch master data with `WITH READ ONLY CONSTRAINT CK_VW_BRANCH_READONLY`. Oracle records a view constraint as `ENABLED / NOT VALIDATED`; table constraints remain `ENABLED / VALIDATED`. |

`queries/test_queries.sql` queries all four views and runs join, `GROUP BY`, and
subquery examples. Their results are recorded in `screenshots/phase4_queries.txt`.
PDB-labeled PNG evidence is provided beside the transcripts.

## Load, clean, and validate evidence

The synthetic local source CSV contains 550 order rows and 14 columns. SQL*Loader
loaded all 550 rows into the text-only staging table with zero rejects. Cleaning
counts are recorded by `database/dml/06_clean.sql`; source rows are then merged
parent-first by `database/dml/07_load_tables.sql`.

The imported source counts are 49 customers, 5 branches, 550 orders, 550 order
items, 550 payments, and 493 collections. The 57 rows without a pickup date are
retained as orders but do not create collection rows. Existing application
records remain alongside the imported source records. Validation reports zero
unloaded imported rows and zero orphans across live order, service, payment,
collection, status-history, and claim references, including all archived child
tables. Constraint and delete-rule rejection tests
are in `screenshots/phase4_constraint_tests.txt` and
`screenshots/phase4_delete_rule_tests.txt`; full validation is in
`screenshots/phase4_validation.txt`. PNG captures of each transcript are
provided in the same folder. `phase4_staging_load.png` shows the staged row
count with the target PDB; `05_staging_load.log` records SQL*Loader's zero
rejects.

## Phase VI policy and auditing tables

Phase VI adds three support tables without renaming or changing any Phase IV/V
application table. Each table is in 3NF: employee-account attributes depend
only on the username key, holiday attributes depend only on the calendar-date
key, and each audit-event attribute depends on the audit identity. The audit
table intentionally has no FK to user accounts or business tables, so deleting
or changing a live row cannot erase or invalidate an audit record. The
employee registry is keyed by Oracle username because Oracle accounts are
managed in the data dictionary, not represented by a project table.

### HOLIDAYS — public holiday calendar

One row represents one public holiday date. The date PK prevents duplicate
calendar days, and the midnight check prevents time components from breaking
exact-date policy lookups.

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `HOLIDAY_DATE` | `DATE` | No | `PK_HOLIDAYS`; `NN_HOLIDAYS_HOLIDAY_DATE`; `CK_HOLIDAYS_MIDNIGHT` | Calendar day used by the policy function; one holiday entry per date and no time-of-day component. |
| `HOLIDAY_NAME` | `VARCHAR2(120)` | No | `NN_HOLIDAYS_HOLIDAY_NAME` | Human-readable holiday name included in clear denial messages and audit records. |
| `CREATED_BY` | `VARCHAR2(128)` | No | default `USER`; `NN_HOLIDAYS_CREATED_BY` | Records which database account entered the calendar date. |
| `CREATED_AT` | `TIMESTAMP(6)` | No | default `SYSTIMESTAMP`; `NN_HOLIDAYS_CREATED_AT` | Records when the holiday was entered for maintenance and review. |

### PHASE6_EMPLOYEE_USERS — employee database-account registry

One row maps a database username to the employee DML policy. It is separate
from Oracle's account dictionary because a database FK to an Oracle user is
not available to this schema. Only the schema administrator maintains this
table; employee roles cannot change their own policy membership.

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `DB_USERNAME` | `VARCHAR2(128)` | No | `PK_PHASE6_EMPLOYEE_USERS`; `NN_EMPLOYEE_USERS_DB_USERNAME` | Uppercase Oracle session username used to identify an employee session; unique per account. |
| `ENABLED` | `CHAR(1)` | No | default `'Y'`; `CK_PHASE6_EMPLOYEE_ENABLED`; `NN_EMPLOYEE_USERS_ENABLED` | Enables or suspends policy membership without deleting the account mapping; only `Y`/`N` is allowed. |
| `CREATED_AT` | `TIMESTAMP(6)` | No | default `SYSTIMESTAMP`; `NN_EMPLOYEE_USERS_CREATED_AT` | Records when the employee mapping was provisioned. |

### DML_AUDIT_LOG — autonomous DML policy audit events

One row records a policy decision for one attempted statement. Audit writes are
committed in an autonomous transaction so denied changes remain logged after
the triggering statement is cancelled. The table intentionally has no FK to
business data or employee accounts, preserving evidence independently of later
deletes or account cleanup.

| Column | Data type | Null? | Constraint / default | Why / description |
|---|---|---:|---|---|
| `AUDIT_ID` | `NUMBER` identity | No | `PK_DML_AUDIT_LOG`; `NN_DAL_AUDIT_ID` | Surrogate event identifier; audit rows are append-only and need a stable key. |
| `DB_USERNAME` | `VARCHAR2(128)` | No | `NN_DAL_DB_USERNAME` | Oracle session user who attempted the statement; retained as text even if that account is removed later. |
| `EVENT_TIMESTAMP` | `TIMESTAMP(6)` | No | default `SYSTIMESTAMP`; `NN_DAL_EVENT_TIMESTAMP` | Time the policy decision was recorded. |
| `TABLE_NAME` | `VARCHAR2(30)` | No | `NN_DAL_TABLE_NAME` | Existing project table affected by the statement. |
| `OPERATION` | `VARCHAR2(6)` | No | `CK_DML_AUDIT_OPERATION`; `NN_DAL_OPERATION` | Restricts the event type to `INSERT`, `UPDATE`, or `DELETE`. |
| `RESULT` | `VARCHAR2(7)` | No | `CK_DML_AUDIT_RESULT`; `NN_DAL_RESULT` | Records the policy decision as `ALLOWED` or `DENIED`. |
| `BUSINESS_DATE` | `DATE` | No | `NN_DAL_BUSINESS_DATE` | Effective date used by the weekday/holiday rule, including the owner-only simulated date used by tests. |
| `HOLIDAY_NAME` | `VARCHAR2(120)` | Yes | — | Snapshot name of the holiday that caused a denial; null for non-holiday decisions. |
| `AFFECTED_ROWS` | `NUMBER(10)` | No | default `0`; `CK_DML_AUDIT_ROWS`; `NN_DAL_AFFECTED_ROWS` | Row count collected by the compound `ORDERS` trigger; zero is the default for statement triggers. |
| `ERROR_CODE` | `NUMBER` | Yes | — | Oracle/application error code when policy denies the statement. |
| `ERROR_MESSAGE` | `VARCHAR2(1000)` | Yes | — | Clear policy-denial message retained for diagnosis and reporting. |
| `CLIENT_IDENTIFIER` | `VARCHAR2(64)` | Yes | — | Identifies the source session; the backend sets `LAUNDRYTRACK_API` server-side so API attempts can be audited separately from direct database sessions. |

`IDX_DML_AUDIT_EVENT` on `(EVENT_TIMESTAMP, DB_USERNAME)` supports recent
audit queries filtered by time and session user. The Phase VI tables and their
named constraints are created by `plsql/triggers/01_phase6_tables.sql`; the
generated-name migration is `plsql/triggers/09_phase6_name_constraints.sql`.
The Phase VI tables and their indexes use the same Phase III data and index
tablespaces.
