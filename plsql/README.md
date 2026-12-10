# LaundryTrack Phase V — PL/SQL Design

Student: Uwase Honorine | Student ID: 20252SEN390 | Group: B  
Project: LaundryTrack | Database: Oracle 21c | PDB: `B_20252SEN390_HONORINE_LT_DB`

This phase adds database-side order workflows and analytics without renaming or
replacing any Phase IV table. It uses the existing `CUSTOMERS`, `SERVICES`,
`ORDERS`, `ORDER_ITEMS`, `PAYMENTS`, `COLLECTIONS`, `ORDER_STATUS_HISTORY`,
`ORDER_ARCHIVE`, and archive-child tables.

## Design questions

### 1. Business problems and why the logic belongs in Oracle

| Object | LaundryTrack problem solved | Why it belongs in the database |
|---|---|---|
| `PR_CREATE_ORDER` | Creates an order header and its first priced service line as one unit. | The order and its line must agree, and the price snapshot must come from the current service row. |
| `PR_RECORD_PAYMENT` | Rejects non-positive or over-balance payments and returns the remaining balance. | The balance must be calculated consistently from current order lines and payments, under an order-row lock, independent of which client submits the payment. |
| `PR_SET_ORDER_STATUS` | Normalizes and validates a status update; the existing trigger records the status history. | The `ORDERS` check constraint and history trigger remain authoritative for every client. |
| `PR_COLLECT_ORDER` | Allows collection only for a `READY`, fully-paid order and records the handover. | Locking the order and changing its status with the collection row must be atomic. |
| `LAUNDRYTRACK_PHASE5_PKG.ARCHIVE_OLD_ORDERS` | Moves eligible closed orders and all dependent history to the archive in batches. | Parent/child integrity and rollback must be enforced together, even when a batch contains many orders. |
| `FN_ORDER_TOTAL` | Calculates the line total from live or archived line snapshots; called by `FN_BALANCE_DUE` and available to reports. | These calculations need one consistent definition for reports and other database clients. |
| `FN_PAID_TOTAL` | Calculates payments from live or archived payment rows; called by `FN_BALANCE_DUE` and available to reports. | The same payment history must be counted after archive movement as well as before it. |
| `FN_BALANCE_DUE` | Calculates the non-negative balance; called by `PR_RECORD_PAYMENT` and `PR_COLLECT_ORDER`. | Payment and handover decisions must use the same balance rule for live or archived orders. |
| `FN_CUSTOMER_LIFETIME_VALUE` | Calculates paid lifetime value across live and archived orders; called by customer reporting queries. | Customer reporting must retain historical value after old orders leave the operational tables. |

### 2. Surviving future column changes

Procedure and function parameters and local variables use table-column `%TYPE`
anchors wherever their meaning matches a column. The archive cursor uses
`ORDERS.ORDER_ID%TYPE`; the batch limit and retention interval use
`PLS_INTEGER`. Queries name columns explicitly rather than relying on
`SELECT *`, so adding a table column does not silently change a routine's
insert mapping.

### 3. Values that may change

The archive retention period and bulk-fetch size are procedure parameters with
documented defaults, not embedded business constants. Status values such as
`READY`, `COLLECTED`, and `CANCELLED` are part of the existing order workflow
and CHECK constraint; if the domain changes, update the schema constraint and
the corresponding workflow/archive rules together. Payment methods are
normalized and validated by their existing named CHECK constraint. Amounts and
prices come from order-line, service, and payment data; no currency conversion
or price is embedded in PL/SQL.

### 4. Oracle errors and user-readable messages

The routines reject missing IDs, invalid quantities/amounts, missing parents,
unknown services, invalid status values, duplicate collection attempts, and
ineligible archive parameters with `RAISE_APPLICATION_ERROR` messages. They
translate expected Oracle errors such as `NO_DATA_FOUND`, `DUP_VAL_ON_INDEX`,
and check/FK violations where the calling user can take corrective action.
Unexpected errors are re-raised after rolling back to the routine's savepoint;
they are never converted into a success-shaped response.

### 5. Transaction ownership

No procedure commits. The caller owns the final `COMMIT` or `ROLLBACK`, so a UI,
batch job, or test can compose several operations into one transaction.
Multi-statement procedures establish a savepoint and roll back to it if any
step fails. Tests establish their own outer savepoint and roll back all test
data after assertions.

The application-side transaction pattern is: call the procedure, commit only
after the complete business operation succeeds, and roll back the caller's
transaction if a later step fails. Keeping `COMMIT` out of a reusable database
routine lets a client combine order creation, payment, and status changes into
one unit when appropriate.

### 6. Window-function business questions

| Query | Business question and decision it supports |
|---|---|
| Daily branch order ranking (`DENSE_RANK`) | Which orders contribute the most value at each branch each day? Managers can review high-value orders and daily workload. |
| Previous payment comparison (`LAG`) | How does each customer's payment compare with their previous payment? Staff can spot unusually small or large payments. |
| Running branch collections (`SUM ... ROWS`) | How much has each branch collected as the business day progresses? Managers can monitor daily cash flow. |
| Latest order per customer (`ROW_NUMBER`) | What is each customer's most recent order? Staff can focus follow-up on current customer activity. |

### Explicit cursor and bulk-processing choice

The package cursor finds old `COLLECTED` or `CANCELLED` orders and locks each
eligible order while it is archived. `BULK COLLECT ... LIMIT` fetches a batch
of IDs at once, and `FORALL` copies/deletes each child table in batches. This
avoids a PL/SQL-to-SQL context switch for every row and is appropriate when an
archive run contains many orders and their dependent history. The caller
should commit promptly after a successful archive so those row locks are
released.

### 7. Proving compilation

Run the numbered scripts in `functions/`, `procedures/`, then `packages/`
against the project PDB. After compilation, run
`tests/04_phase5_compile.sql`: every Phase V object must be `VALID` and the
`USER_ERRORS` count for those objects must be zero. `SHOW ERRORS` output is
also captured in the test transcript.

### 8. Naming convention

Schema objects use `FN_` for functions, `PR_` for standalone procedures, and
`LAUNDRYTRACK_PHASE5_PKG` for the package. Package-private helpers use
`P_`; cursors use `C_`; local variables use `L_`; constants use `C_`;
exceptions use `E_`; parameters use `P_`. These prefixes make call direction,
scope, and intent visible during review and make test output easier to map to
source files.

## Testing questions and evidence

### Implemented objects

| Object | Parameters / behavior |
|---|---|
| `FN_ORDER_TOTAL` | `IN order_id`; sums stored line-price snapshots in live and archive tables. |
| `FN_PAID_TOTAL` | `IN order_id`; sums payment events in live and archive tables. |
| `FN_BALANCE_DUE` | `IN order_id`; calculates the non-negative balance across live and archived history. |
| `FN_CUSTOMER_LIFETIME_VALUE` | `IN customer_id`; sums payments across live and archived orders. |
| `PR_CREATE_ORDER` | `IN customer, service, quantity, due date, notes`; `OUT order_id`; creates header and first item atomically. |
| `PR_RECORD_PAYMENT` | `IN order, amount, method, reference`; `OUT balance_after`; locks the order before checking and inserting payment. |
| `PR_SET_ORDER_STATUS` | `IN order_id`; `IN OUT new_status`; normalizes status and relies on the existing history trigger. |
| `PR_COLLECT_ORDER` | `IN order_id, collector`; `OUT collected_at`; requires `READY` and no balance due. |
| `LAUNDRYTRACK_PHASE5_PKG.ARCHIVE_OLD_ORDERS` | `IN months, batch_size`; `OUT archived_count`; private cutoff and batch helpers, explicit `FOR UPDATE` cursor, `BULK COLLECT`, and `FORALL`. |

Every routine reports expected invalid inputs with a meaningful Oracle
application error. Multi-statement procedures use savepoints and roll back
their own partial changes on failure. They do not `COMMIT`: the calling
application or job owns the final transaction decision. The tests use an outer
savepoint and roll it back so they do not leave test customers, orders, or
archives behind. Run tests in a dedicated SQL Developer connection if you
have other uncommitted work in the worksheet.

### Test order and results

Run `tests/06_phase5_run_all.sql` from the project root for the complete
install-and-test sequence, or run the component scripts individually in this
order:

1. `tests/04_phase5_compile.sql` — checks all ten function, procedure, package,
   and package-body objects are `VALID` and `USER_ERRORS` is empty.
2. `tests/01_phase5_functions.sql` — checks computed totals, lifetime value,
   null IDs, and missing records.
3. `tests/02_phase5_procedures.sql` — checks normal and invalid inputs,
   payment boundaries, status/collection workflow, and a deliberately failed
   service lookup after order-header insertion to prove savepoint rollback.
4. `tests/03_phase5_archive_batch.sql` — checks all five archive children,
   invalid retention, duplicate handling, rollback of a partially copied
   batch, and calculation of totals/lifetime value after rows enter archive
   tables.
5. `tests/05_phase5_analytics.sql` — runs all four window-function reports.

The scripts were run successfully against
`B_20252SEN390_HONORINE_LT_DB`: all ten objects compiled `VALID`, there were
zero compiler errors, all assertions passed, each analytic query returned
rows, and a follow-up check found no persisted test fixtures. The SQL*Plus
transcript is saved at `screenshots/phase5_sqlplus_results.txt`; capture the
same outputs in SQL Developer with the PDB name visible for the required
image evidence.

In SQL Developer, open `tests/06_phase5_run_all.sql` and use **Run Script
(F5)** while connected to `HONORINE_ADMIN` in
`B_20252SEN390_HONORINE_LT_DB`. The runner prints the current PDB first.
Alternatively, run the numbered scripts in `functions/`, `procedures/`, then
`packages/` individually. Do not run the Phase IV table-creation or constraint
scripts again.
