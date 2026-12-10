# Phase VI — Advanced Programming and Auditing

**Student:** Uwase Honorine  
**Student ID:** 20252SEN390  
**Group:** B  
**Project:** LaundryTrack  
**Database:** Oracle 21c XE, PDB `B_20252SEN390_HONORINE_LT_DB`

## Implementation summary

> **Phase VII security update:** the original backend tests and screenshots described below used the unmapped `HONORINE_ADMIN` connection. The configured local PDB now has a provisioned, non-DBA `LT_API_USER` registered under the employee policy. The API rejects DBA/operator sessions, wrong PDBs and unmapped users. Live validation confirmed the API health response reports the project PDB and `LT_API_USER`; the updated policy test and the weekday-denial path of the order test both denied and audited writes. The successful order/payment path still requires a non-holiday weekend. Earlier Phase VI output remains historical evidence, not proof of the new connection configuration.

Phase VI adds a `HOLIDAYS` calendar, a registry of employee database accounts,
an autonomous `DML_AUDIT_LOG`, a weekday/holiday policy package, statement-level
triggers on the existing business tables, and one compound trigger on `ORDERS`.
Existing application table names were preserved. `LT_EMPLOYEE` grants normal
operational DML on the active tables; `LT_AUDITOR` can read the holiday and
audit tables. Employees do not receive write access to archive or staging data.

In the original Phase VI test configuration, the backend connected as
`HONORINE_ADMIN`, which was not registered as an employee and therefore could
write on weekdays. Phase VII replaces that local exception with the mapped
`LT_API_USER` account and connection checks. The browser app remains bound to
localhost without end-user authentication; use authenticated identities and
tighter database grants before deployment.

Install from the project root using SQL*Plus or SQL Developer:

```sql
@tests\00_phase6_install.sql
@tests\04_phase6_run_all.sql
```

The two account-security tests are run in separate sessions, as their headers
describe. The temporary users used during validation were removed afterwards.

## Report questions

### 1. Holidays and the upcoming month

`HOLIDAYS.HOLIDAY_DATE` stores a date at midnight and is its primary key, so a
calendar date cannot be entered twice. `fn_is_upcoming_month_holiday` calculates
the start of the next calendar month as
`TRUNC(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1), 'MM')` and uses a half-open range
ending at the start of the following month. `ADD_MONTHS` handles December-to-
January rollover without special-case year logic. The policy function checks
the exact effective DML date against the calendar; holidays remain stored after
their month so the day-of-operation check continues to work.

The automated test simulated 2026-12-02 and confirmed the seeded 2027-01-01
New Year's Day entry belongs to the upcoming month, including the year
boundary. The automated test also creates a temporary next-month holiday when
necessary and rolls it back.

### 2. Triggers and the compound trigger

Simple `BEFORE STATEMENT` triggers call one shared policy function and write one
audit event per DML statement on each existing business table. `ORDERS` uses a
compound trigger: its before-statement section performs the policy check, its
after-each-row section counts affected rows, and its after-statement section
adds that count to the audit event. This shared statement state avoids one
separate audit write per order row and produces a reliable statement-level row
count. It does not query or modify `ORDERS` from a row-level section.

### 3. Auditing denied actions

`phase6_audit_pkg.log_attempt` is an autonomous transaction. It inserts and
commits the `DENIED` record before the policy raises `ORA-20060`; the caller's
statement is cancelled, but its audit record survives rollback. Successful
policy checks are logged as `ALLOWED`. These values describe the policy
decision. Oracle unified auditing separately captures unsuccessful DML that
fails before a table trigger can run, including missing object privileges.

The custom log stores the database username, timestamp, table, operation,
result, effective business date, holiday, error details, client identifier,
and affected row count for the compound `ORDERS` trigger. Access to the log is
read-only through `LT_AUDITOR`. `IDX_DML_AUDIT_EVENT` indexes event time and
database username to support recent per-user audit review.

### 4. SQL Trace and TKPROF comparison

The two read-only workloads were traced separately in the PDB and formatted
with Oracle TKPROF. Counts and times below are for each main query in its
TKPROF report; Oracle's recursive optimizer-statistics statements are not
included in this comparison.

| Workload | Parse | Execute | Fetch | Rows returned | Total elapsed |
|---|---:|---:|---:|---:|---:|
| Point order/customer lookup | 1 (0.04 s) | 1 (0.00 s) | 2 (0.00 s) | 1 | 0.04 s |
| Grouped payment/order summary | 1 (0.01 s) | 1 (0.00 s) | 21 (0.00 s) | 295 | 0.02 s |

Both statements parsed and executed once. The report query needed more fetch
calls because it returned 295 grouped rows instead of one; it also performed
grouping and ordering. The observed total elapsed time was still only 0.02
seconds on this local dataset, compared with 0.04 seconds for the point lookup,
so no speculative index was added. The plan already uses the `PAYMENTS` order
foreign-key index; for larger history, filter the report by date and remeasure
before considering a composite index.

### 5. Access control

`LT_EMPLOYEE` has SELECT and operational DML privileges on `BRANCHES`,
`CUSTOMERS`, `SERVICES`, `ORDERS`, `ORDER_ITEMS`, `PAYMENTS`, `COLLECTIONS`,
`ORDER_STATUS_HISTORY`, and `DAMAGE_CLAIMS`. Triggers apply the weekday and
holiday policy to these tables and all archive/staging tables. Employee users
cannot modify `HOLIDAYS`, the employee registry, or the audit log.
`LT_AUDITOR` has SELECT only on `HOLIDAYS` and `DML_AUDIT_LOG`.

An administrator provisions an employee database account by granting
`CREATE SESSION` and `LT_EMPLOYEE`, then inserting its uppercase database
username into `PHASE6_EMPLOYEE_USERS`. The temporary employee test account
received the employee role, was registered, was denied a weekday INSERT with
`ORA-20060`, and was removed after the test. A separate account with SELECT but
no DML privilege received `ORA-01031` on INSERT; the unified audit trail
recorded the failed statement. Oracle returned a non-zero audit `RETURN_CODE`
(2004 in this run); the SQL*Plus client showed the actual `ORA-01031` error.
The original backend used an unmapped manager connection. Phase VII provisions
`LT_API_USER` as a non-DBA account, registers it in the employee table, and
grants the API its current-schema access. `backend/src/db.js` validates the
connected user, expected PDB, active `LT_EMPLOYEE` role, lack of DBA/operator
roles, and the account's own enabled mapping on every connection. It also sets
the fixed `LAUNDRYTRACK_API` client identifier. The browser remains a
localhost-only demonstration without end-user authentication.

### 6. SQL injection

The existing backend SQL uses Oracle bind variables for request values. For
example, the customer endpoint binds `full_name`, `phone`, and `email` instead
of concatenating them into the SQL statement. The test sent the harmless
injection-shaped name `x' OR 1=1 --` through the local API, verified it
round-tripped as one literal customer name, and deleted the test row. The same
literal-value test is available in `tests/02_phase6_sql_injection.sql`. No
request value is passed to dynamic SQL. The updated API uses the mapped
non-DBA account, so its writes are subject to the same weekday/holiday trigger
policy as other registered employees.

### 7. Testing date-dependent rules

The owner-only `LT_PHASE6_CTX` application context lets the test package
simulate an effective date without changing the database clock or granting
employees a bypass. It cannot change which session user the trigger audits;
the actual employee-role test used a real temporary mapped database user.
Tests simulated a weekday and weekend, checked the next-month holiday, and
verified INSERT/UPDATE/DELETE denials, weekend allowance, clear errors,
autonomous audit persistence, and the compound trigger row count. The weekend
test's allowed customer and order rows, the holiday fixture, and test employee
mapping were rolled back; committed autonomous audit records were intentionally
retained.

### 8. Feedback

**Feedback draft — personalize before submission:** The shared policy function
and autonomous logger worked well because the same rule is applied consistently
across the existing tables and denied attempts remain visible after rollback.
The most difficult part was separating trigger-level policy denials from
privilege failures, which happen before a table trigger can run; Oracle unified
auditing provides evidence for the latter. Next, I would add authenticated
manager and employee identities, narrow the shared employee role's direct DML
grants, and test the policy with multiple real employee sessions.

## Validation and evidence

The Phase VI runner reported all Phase VI packages and triggers `VALID`, no
compile errors, and all Phase VI constraints `ENABLED` and `VALIDATED`.
Weekday INSERT, UPDATE, and DELETE were rejected with clear `ORA-20060`
messages; weekend INSERT succeeded; holiday INSERT was rejected; the custom
audit log contained four denied and three allowed events for the focused run.
The compound trigger reported one affected order row. The SQL injection-shaped
API input remained a literal value. The Phase V regression suite also passed.
The earlier API health and HTTP results below were recorded with the
`HONORINE_ADMIN` configuration and are historical, not validation of the
Phase VII connection guard. The updated
`tests/06_phase6_api_policy_test.mjs` verifies a denied-and-audited weekday or
holiday write, or an allowed weekend write. The updated
`tests/07_phase6_api_order_test.mjs` checks policy denial on weekdays/holidays
and runs its complete order workflow on a non-holiday weekend. Both tests were
run against the configured local PDB; the current weekday run exercised the
denial/audit path, not the weekend success path. Run the weekend path when the
database date permits.
A live HTTP check on 2026-12-01 also POSTed a temporary customer through
`/api/customers` and received HTTP 201; the database recorded the INSERT as
`ALLOWED`, and the test then removed the row. The insert and cleanup remain
visible as audit events. This is historical Phase VI evidence only.

### Captured application screenshots

These are real captures from the running LaundryTrack frontend and health
endpoint with the earlier connection configuration. They do not prove the
Phase VII `LT_API_USER` guard; the fresh Phase VII captures below show the
configured PDB and account.

![LaundryTrack dashboard connected to the project PDB](../screenshots/phase6_frontend_pdb.png)

![Historical weekday customer denial before the trusted local manager exception](../screenshots/phase6_weekday_denial_viewport.png)

![API health response showing the PDB and connected database user](../screenshots/phase6_database_health.png)

### Current Phase VII live PDB evidence

![Current dashboard connected to the project PDB](../screenshots/phase7_live_dashboard.png)

![API health response showing the project PDB and LT_API_USER](../screenshots/phase7_api_health.png)

### SQL*Plus test-output screenshots

These are browser screenshots of the actual SQL*Plus transcript files; they
are not screenshots of the SQL Developer interface. The full-page capture
`../screenshots/phase6_sqlplus_test_results.png` contains the complete Phase VI
run, including weekday INSERT/UPDATE/DELETE denials, weekend allowance,
holiday denial, audit persistence, compound-trigger row count, SQL-injection
literal handling, object validity, and enabled/validated constraints.

![PDB and weekday policy test output](../screenshots/phase6_sqlplus_core_test_viewport.png)

![Mapped employee denied weekday DML](../screenshots/phase6_employee_role_test_results.png)

![Unprivileged user blocked with ORA-01031](../screenshots/phase6_privilege_test_results.png)

Text transcripts are in `../screenshots/phase6_sqlplus_results.txt`,
`../screenshots/phase6_employee_role_results.txt`,
`../screenshots/phase6_privilege_results.txt`, and
`../screenshots/phase5_regression_phase6.txt`, and
`../screenshots/phase6_api_policy_results.txt`. These transcripts document the
SQL*Plus tests for UPDATE/DELETE, weekend and holiday behavior, privileges,
SQL injection, and Phase V regression. The API transcript records the previous
connection configuration and is historical. Run `../queries/phase6_evidence.sql` in SQL
Developer to display the PDB name, recent API audit events, and policy summary
counts when additional application screenshots are needed.

TKPROF reports are `../trace/01_point_lookup.tkprof.txt` and
`../trace/02_payment_summary.tkprof.txt`. Raw trace files remain in Oracle's
diagnostic trace directory; the repeatable SQL Trace scripts are in `../trace/`.
Full-page browser captures of both TKPROF outputs are
`../screenshots/phase6_tkprof_point_lookup.png` and
`../screenshots/phase6_tkprof_payment_summary.png`.
