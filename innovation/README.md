# LaundryTrack interactive innovation

## What it does

LaundryTrack's Phase VII innovation is a live operations dashboard that reads
and updates the project's Oracle database. The React interface shows the
connected PDB and database user, orders, customers, services, damage claims,
and summary KPIs. It supports customer registration, order creation, payments,
status changes, collection and damage-claim submission.

## Toolchain and source

- Oracle Database 21c XE, PDB `B_20252SEN390_HONORINE_LT_DB`
- React 18.3, Vite 5.4 and Tailwind CSS 3.4
- Express 4.21 and node-oracledb 6.x
- Backend: [`../backend/src/server.js`](../backend/src/server.js) and
  [`../backend/src/db.js`](../backend/src/db.js)
- Frontend: [`../frontend/src/App.jsx`](../frontend/src/App.jsx)

The source remains in `backend/` and `frontend/` as the canonical application
implementation; it is linked here instead of copied and allowed to drift.

## Connect to your PDB

1. Finish Phases V and VI. As `HONORINE_ADMIN` in the project PDB, run
   `@database\setup\07_create_api_user.sql` once. It creates `LT_API_USER`,
   grants `LT_EMPLOYEE`, creates own-user policy/audit views and registers
   the account. Enter a new private password at the hidden prompt.
2. From the repository root, copy `backend\.env.example` to `backend\.env`.
   Set `ORACLE_PASSWORD` and `ORACLE_CONNECT_STRING` locally; keep the example
   `ORACLE_USER`, `ORACLE_PDB_NAME` and `ORACLE_SCHEMA` consistent with the
   provisioned account and your PDB. Do not commit `.env` or paste secrets into
   screenshots.
3. In `backend\`, run `npm ci` and then `npm run dev`.
4. In a separate terminal, from `frontend\`, run `npm ci` and `npm run dev`.
5. Open `http://localhost:5173`. Verify the displayed PDB and account; the
   backend health route is `http://127.0.0.1:4000/api/health`.
6. Confirm the target database contains the schema and Phase V/VI objects
   before using order, payment, collection or audit features. Follow the
   root README's database installation order.

## Data access and business rules

The API connects through node-oracledb, uses bind parameters for values from
requests, and calls PL/SQL routines for order creation, payment, collection
and status changes. Database triggers remain responsible for the
weekday/holiday policy and audit logging; application validation is not a
replacement for database enforcement. The health endpoint queries
`SYS_CONTEXT('USERENV','CON_NAME')` and `USER` so a presenter can prove which
database the UI is using.

## Security behavior and remaining limitation

The API connection guard verifies the configured account and PDB, rejects
DBA/operator roles, requires `LT_EMPLOYEE` and an enabled current-user mapping,
then sets `CLIENT_IDENTIFIER=LAUNDRYTRACK_API`. The provisioning script grants
the application package/procedure access and a view restricted to the session's
own audit rows. Policy triggers still decide whether writes are allowed; on
weekdays or public holidays the mapped API user receives ORA-20060 and a
durable `DENIED` audit event. Bind variables keep request data separate from
SQL text, and the API has no arbitrary-SQL endpoint.

The browser UI has no end-user authentication and is bound for local
demonstration only. The `LT_EMPLOYEE` database role also has operational DML
grants, so a person who obtains its database credentials could issue direct SQL
and bypass workflow procedures on an allowed day. Keep the password private;
for deployment, replace shared employee credentials with authenticated users
and tighter object-level grants or dedicated PL/SQL APIs for each write.

For production, provision authenticated application identities and a
least-privilege service account, register each employee session for policy
enforcement, protect the API with authorization/CSRF/rate-limit controls, and
prove that no direct-write path bypasses the intended rules.

## Live evidence and tests

The current configured-PDB evidence is
[`screenshots/phase7_live_dashboard.png`](screenshots/phase7_live_dashboard.png)
and [`screenshots/phase7_api_health.png`](screenshots/phase7_api_health.png);
the health response displays both the live PDB and `LT_API_USER`. These files
were captured from the configured PDB; recapture if the target PDB or data
changes before the exam. The older
[`screenshots/phase6_frontend_pdb.png`](../screenshots/phase6_frontend_pdb.png)
is retained as historical evidence. Run the API policy and order regressions
from the repository root:

```powershell
node tests\06_phase6_api_policy_test.mjs
node tests\07_phase6_api_order_test.mjs
```

Additional denial, SQL injection, access-control and audit demonstrations are
documented in [`../docs/phase6_report.md`](../docs/phase6_report.md).
