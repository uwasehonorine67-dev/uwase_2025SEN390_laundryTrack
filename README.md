# LaundryTrack

**Student:** Uwase Honorine  |  **ID:** 20252SEN390  |  **Group:** B
**Course:** Database Development with Oracle PL/SQL  |  **Instructor:** Eric Maniraguha
**PDB:** `B_20252SEN390_HONORINE_LT_DB` (Oracle 21c XE)
**Domain:** Business and Entrepreneurship (small service business: laundry and garment care)
**Keywords:** Laundry Management, Order Tracking, Payment Control

## Problem statement
Small laundries often use paper tickets, which leads to lost clothes, price disputes, unpaid orders released by mistake and no customer history.

## Objectives
**Main objective:** Build an Oracle PL/SQL database that tracks each laundry order from drop-off to payment and collection.

**Specific objectives:**
1. Record customers, items, prices, payments and collections.
2. Block the release of unpaid orders using PL/SQL rules.
3. Track order status and produce daily income and pending-order reports.
4. Audit all data changes and denied actions.

## Data source
The project uses the synthetic **Mr Klean Laundry Business Analytics Dataset** from [Kaggle](https://www.kaggle.com/datasets/uzedkitchen/mr-klean-laundry-business-analytics-dataset), licensed CC BY 4.0. The Kaggle listing describes 1,000 records; the local CSV has 550 rows × 14 columns and is 70,767 bytes. Verify and document why the local row count differs from the published listing before submission. The dataset card records this issue, source attribution and raw quality findings: [`data/dataset_card.md`](data/dataset_card.md). The raw CSV is in [`data/raw/`](data/raw/).

The Phase 0 proposal planned to collect permissioned local records; this implementation uses the public synthetic dataset instead. Explain the actual reason for that change in the final submission.

## Innovation
**Option:** User interface.
**Tools:** React dashboard, Express API and node-oracledb connected to the project PDB. The interface reads live customer, service, order, claim and PDB-health data; order creation, payments, collection and status changes use the database PL/SQL routines where implemented. See [`innovation/`](innovation/).

## Database design
The Oracle schema is normalized to 3NF. Core tables include `CUSTOMERS`, `BRANCHES`, `SERVICES`, `ORDERS`, `ORDER_ITEMS`, `PAYMENTS`, `COLLECTIONS`, `ORDER_STATUS_HISTORY`, `DAMAGE_CLAIMS` and archive tables. The Phase IV [ERD](docs/design/erd.png), [data dictionary](docs/design/data_dictionary.md) and [normalization notes](docs/design/normalization.md) describe the physical design.

## PL/SQL features
| Feature | Use |
|---|---|
| `PR_CREATE_ORDER` | Creates an order and first priced service line atomically |
| `PR_RECORD_PAYMENT` | Validates and records a payment under an order lock |
| `PR_SET_ORDER_STATUS` / `PR_COLLECT_ORDER` | Changes order status and allows collection only when READY and fully paid |
| `FN_ORDER_TOTAL`, `FN_PAID_TOTAL`, `FN_BALANCE_DUE`, `FN_CUSTOMER_LIFETIME_VALUE` | Shared totals, balance and lifetime-value calculations |
| `LAUNDRYTRACK_PHASE5_PKG` | Batch archival using a cursor, `BULK COLLECT` and `FORALL` |
| Phase V analytics | Four window-function reports (`DENSE_RANK`, `LAG`, running `SUM`, `ROW_NUMBER`) |
| Phase VI triggers and packages | Weekday/holiday policy enforcement and autonomous audit logging, including denied attempts |
| Access control and injection defenses | `LT_EMPLOYEE`/`LT_AUDITOR` roles, unified auditing and bind variables |

## Phase I – Business Process Modeling

**Selected process:** Laundry order intake, processing, payment and collection. A customer drops off clothes, the laundry washes and irons them, the customer pays, and the order is released against a valid ticket.

**Modeling tool:** diagrams.net (draw.io)

**Published diagram link:** https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&highlight=0000ff&edit=_blank&layers=1&nav=1&title=business_process_diagram.drawio&dark=auto#R%3Cmxfile%3E%3Cdiagram%20name%3D%22Laundry%20Order%20Intake%20and%20Processing%22%20id%3D%22YxhVezcfj16jEfzxGYLF%22%3E7V1bc5s4FP41mck%2BbAeBufjRsd000zjx2sl0%2BtSRQTFMAHkFjuP99SuJi7nFJlSAM2naSeAYBDnfx9F3jiRyoYy912sCN%2FYMW8i9kCXr9UKZXMjycKDS78ywjwyqLEWGNXGsyAQOhqXzH4qNyWFbx0JB7sAQYzd0NnmjiX0fmWHOBgnBu%2FxhT9jNX3UD16hkWJrQLVt%2FOFZoR1ZDlQ72b8hZ28mVgRR%2F4sHk4NgQ2NDCu4xJmV4oY4JxGG15r2PkMt8lfonO%2B%2FrGp%2BmNEeSHdU6YaO4ueJj%2F%2B8%2FMmP%2F7evNdmure36pRbiZuOQj3iROCneO50Kd7V3boudQI6KZpO651C%2Fd4y04MQmg%2BJ3tXBAUUynnSKiiYZpDxQ2LtYeL8h%2F0QurGBtkPCmAeKmjtiyS4RH7aznRAtN9Bkx%2B0o9ajtiR61jO8aJPtRS2DA9h3XHWMXE%2F5bKU8q%2B8cvSfAzynyi8S%2F6SeSJF%2BhuY0%2Fcwq1vkf0DYXciS1fbwPFRENDNOcFmtHV5TyxE6MYNvelndCGPDx87%2Fjreh3uP%2BYaBpkFvwy8m0XtwKYsd7P8VXxqREL1mcImxvUbYQyHZ00PsDP2GCft2B67KwIiNcTuDeHef34Xxk7JOm06vtqD3BP01dWz%2BcqpRvtzgXReDboiID0N0haljgyyB6Ubm9zyYOK3fQ%2FFhmeJHn4WTxD9C0ZidBaZZEBlPZiXTTAOtnk5wV6li4ngbhNQ3pBFPgFbFkyRWx%2B0o6tvEyIH0XkQ0qS4iwxIiG%2Bz4Ib8h9Yr%2Bl77I9C7HyY8LdcIeL2aP9vM2vfJYwI3F8%2BNj9ap2QcEmVx%2Bbb5f%2BpwSw4Yb9Jt7rmnWXX1Ybz%2F8SG682iDjUw4hxg7qRdnFofjBVhrwMK1c0JK0Je4yogUZh1%2BG8TbdYhPYtSCx2G3tvhdmJa%2BQjwmhboqyKDGtQRVlDXik8ODLOObSnvIUr5M5x4LC4RY9Z4ZAyM3PAyHXW7IMQb44zWRoR4rzQ7l7W6IUAj%2FMO5ScNjC4ObRQ0IntC62yQyjNdU%2FNBqjXiV3TadYnPkUVWDPYJLkBiJsFDrej4%2BNfRcFQC6RvlDrXcv3CcUjhSnLK92DXFkHVxNvbZz7utt2oYp9QydEDJYwfUAnhHurPfA0%2F%2BsOAtULglPvcjf5oeHPMZhRn0njDJqY%2FWwJKHXaGlfFi0qDRkBgfS7zO8cpjsSpGa0WeKfRwBBgO7vefK6AqqwR850IMcQH49JfBkmMisFK8rQx2okkAlkCROcSCij2A7%2Fb0syV31%2BGrvyQeNP3I1fpa20lStUfJBeRVGii0MKZEgy2QbQJWWeerkIftC7iIeLK0mWAmqXfcZKWAlQJaItsmF8kFMr%2FaZfqMoxmgMulrw2NSNLNNbe8L05qB9lt6D2NhbbQORvYePuSHtPtCr6W4DKvyvd41CkKgu5A7tMqxPnwblazOil8OTmq9vKYXopOtt8byiUvtBgtMCrZ0g6i4O4SnF6HJMEAxZbBo%2FLh%2FuZ9PFX1F4GosMT4U%2BZVAIT0ZbqNUtPp4faryPp6abEHlBVLReIibL%2BAZ5cUz0Rv6fAno7erybLH7%2Bul9Mpovcwewwbv118zCd%2FSbeWgXe2nG8AdBaQlyvW9w8P8RvgmCLqsoDIc49uqIUQz6SaoV8E8ht6Ty9bhnu%2FCAa24gPPCUQZUePDlovHVtahjDcBh2ovWJdB7Ql9%2FS6Vbg%2Fcu8zyL24YpChPmNPW2IPDPSO1J5et3z5h%2BafgeZpRD9kNth%2FcoiH2mS7Jusdsb1uBbjlDvl0pbOEzHeENkzLxpXLrAyeQfKcQSztix%2F9DYtSvFN%2BbNwpl%2BEDhakXQC%2BI3vYEVd0q5yeOVu1X8GmjnsPm0pxFDf8bcq1slh%2Bxvtm0ptMVfTAs1GFkuS2un0eRuMb8jBI0C5q%2BwwC9Ea4eNxbP2ssBK0r%2FDmMyvxe4KrIJtQgmyIPZYipYt3rc3vgMAhRLvQrJoaYrsNH4TGGa4nIfhMhrBBeomOJ3aoRG0Y%2FAdWJKoVKmx7sv18GkQr1uNTYhWNclhJQ7FVEgJA6KZugQXsSTbp0gzBYJxlmhCV1z60b1vAfMWFxddFjycsTcMZ%2B3TBBNojN%2BJ1JUzFEEBYmqFfKx1oYG9bp13Aq8%2FyicxgontAnesTnTGZnjoSDgk%2FYbBFJRImeJ%2BGy45WxJv9%2Fh0HmiJ0UTp94qmkqXCwStfTMBVCNZU5R8spbID%2BGPQtIhfMDQlw5MzEc%2FZ9O7hwxatD%2FCJNY2QgeeipXSYlKWTCsUj1PdKnfLODVYZTEiph3NIeVClWnQezdf6HuwIZvQCNiZMyqH7LjKPWlx0LCUZLSHXd0qd4trFk4nGE1lKTX%2BwOS56dqFBopUVdsSBkbdQm0CadfR8O108AefPcrGdSfcydlk8Iawviyd551TekmimIwuKSN2gs%2F1JF6TaBGU6BSxMJ5raF09iXVLkxX4fhbh94kK8RPoUe3JdALO9kYzJ17aF8%2BWaK8mLxUGWtuTeXVruucX2OZR1eM9NXmuzVsIW0UFIQ%2Fz6yHbi1t1y5TtKQhJUiVUCZ0kgQlV2acVBNuvIsMRZXG%2F85sKC%2F39wkJXWhMWdSuTCdLnMyaW5lKT0Wx0Pf01vh3d5OZ4Vc4aG1HpwGcBYm%2BD%2FAAKXYekFcNoYV3ysK2hTaNuobBlGN8Mo6uBpkqDE4XCCXTcPQ%2BTG0zC7Lq%2FyxvfpK6KdOQc%2BVa6wn3sQscL4rmcQicfacW0TC6q%2FbbAjKuAyCq9NKL8%2BgS8JSY60lhCyQzgrN0kHFI%2F23iNfehOD9arAyWkPPxRWzREr9HRQak3XE6QSx%2B4l%2FxvJdx%2FSecnxn%2Fl91R04D%2BtV%2F8Bkf4rB5wO%2FKf36j9ZpP%2FKZbMO%2FGeUwvTPaFl8bz5VRPq0LEY78OmwV%2F8NPjwnhyVO3uFeXaqKdGl50XH7Lo2Gl3vznybQf3ofj7Qu9eo%2FXaT%2F%2BpCJUVW7N%2F8ZAv2XFOi79d%2BgV%2F%2BJTFOSAni3%2FtPPTeak7%2FX7wE5Vz6yfBpLIfMYQqn0sGNhp6eVdDu7PmyKzm4Qs3XbbvSpxIIlMZXShujFHR%2BRbI%2FZqU9bMBvmR5avjJnX4mt5Oxh6y85r4hKaRi0jYLxJCkyK5Dyr3WmgDksgUKFkv260D5X4dKDQH6oOByRvQCt29lF2J0Z97RaZIWh8SX%2B81RQKSyBxJ78WBg0p%2B9ulTkXmT3ofE1%2FtVoEBkjtQLKZO5hWeUeAKRSVIvPVGyZK7oVOlyLqAj4qdSPczfmpkcEE%2B9O7Q8Z4aLzOvJSouI1CxUpRNkqbAYunAC3Yju4YC0gGVGAAjN6fooJeq9jpgCIDSn62XItNdaIgAiUzFDaCbRRlJslAdY00kvEnMle0l5vDqhDVTo7uFPgkRh5PB3VZTp%2Fw%3D%3D%3C%2Fdiagram%3E%3C%2Fmxfile%3E

**Supporting explanation:** [business_process_explanation.pdf](docs/business_process/business_process_explanation.pdf)

## References
The final APA references used for this project are listed under Phase VII below. The [`research log`](docs/research/RESEARCH_LOG.md) contains source notes; verify any item marked TO READ before citing it in the defence.

## Phase 0 files
| Deliverable | Location |
|---|---|
| Research log | `docs/research/RESEARCH_LOG.md` |
| Proposal (PDF) | `docs/proposal/phase0_proposal.pdf` |
| Presentation (12 slides) | `docs/presentation/laundrytrack_phase0.pptx` |

---

## Phase VII — Documentation, Innovation and Final Presentation

### Identity and repository

- **Project:** LaundryTrack
- **Student:** Uwase Honorine · **Student ID:** 20252SEN390 · **Group:** B
- **Course / instructor:** INSY 8311 — Database Development with PL/SQL / Eric Maniraguha
- **PDB:** `B_20252SEN390_HONORINE_LT_DB`
- **GitHub:** https://github.com/uwasehonorine67-dev/uwase_2025SEN390_laundryTrack

### Business process and database design

Phase I models laundry order intake, processing, payment and collection using **diagrams.net (draw.io)**. The exported [business-process diagram](docs/business_process/business_process_diagram.drawio.pdf) and [explanation](docs/business_process/business_process_explanation.pdf) are in `docs/business_process/`. The Phase II [ERD image](docs/design/erd.png), [data dictionary](docs/design/data_dictionary.md) and [UNF-to-3NF mapping](docs/design/normalization.md) are linked above.

### Phase repository map and evidence

The Phase 0–VI project work remains organized in `data/`, `docs/`, `database/`, `plsql/`, `queries/`, `tests/`, `trace/` and `screenshots/`; the interactive client source is in `backend/` and `frontend/`. Useful evidence includes the [Phase VII live dashboard](screenshots/phase7_live_dashboard.png), [Phase VII API health showing PDB and account](screenshots/phase7_api_health.png), [ERD](docs/design/erd.png), [Phase IV load](screenshots/phase4_load.png), [weekday policy denial](screenshots/phase6_weekday_denial.png), and [Phase VI SQL test output](screenshots/phase6_sqlplus_core_tests.png). The Phase VII captures were taken from the configured live PDB; older captures document earlier project tests.

### How to install and run

Use Oracle Database 21c XE, SQL Developer or SQL*Plus, SQL*Loader, Node.js/npm and a modern browser. Run database scripts from the repository root in the target PDB unless noted. Do not rerun setup or one-time DDL against an existing populated database.

1. As `SYSDBA` in `CDB$ROOT`, run `@database\setup\01_create_pdb.sql`; enter a private PDB admin password when prompted. Run `@database\setup\02_create_user.sql` and `@database\setup\03_tablespaces.sql` as instructed in [`database/setup/README.md`](database/setup/README.md). Run `04_archive_log.sql` from the CDB root as a check only; then run `05_verify.sql` and optionally `06_em_express.sql` with the required privileges.
2. Connect to `B_20252SEN390_HONORINE_LT_DB` as `HONORINE_ADMIN`. On a new PDB, run `@database\schema\06_create_schema.sql` once. The seed file `database\schema\07_seed_demo.sql` is optional and only for an empty demonstration schema; do not combine its fixtures with the imported dataset.
3. Apply the Phase IV migrations in order: `@database\ddl\01_create_tables.sql`, `02_constraints.sql`, `03_indexes.sql`, `04_views.sql`, then `05_archive_upgrade.sql`.
4. Create the staging table with `@database\dml\05_staging_load.sql`. From the project root, run SQL*Loader: `sqlldr userid=honorine_admin@b_20252sen390_honorine_lt_db control=database\dml\05_staging_load.ctl log=screenshots\05_staging_load.log`; enter the password only at the prompt. Then run `@database\dml\06_clean.sql`, `@database\dml\07_load_tables.sql`, and `@database\schema\08_reporting.sql`.
5. Run the Phase IV checks: `@database\tests\08_constraint_tests.sql`, `@database\tests\09_cascade_tests.sql`, `@database\tests\10_validation.sql`, and `@queries\test_queries.sql`.
6. Install and test Phase V with `@tests\06_phase5_run_all.sql`. Install Phase VI with `@tests\00_phase6_install.sql`, then run `@tests\04_phase6_run_all.sql`. The account privilege and mapped-employee tests (`tests\03_phase6_privilege_test.sql` and `tests\05_phase6_employee_role_test.sql`) need separate database sessions; follow their file headers and Phase VI report.
7. As `HONORINE_ADMIN` in the project PDB, run `@database\setup\07_create_api_user.sql` once to create the non-DBA `LT_API_USER`, map it as an employee and grant the API role's Phase VI privileges. Enter a new private password (at most 30 characters) at the hidden prompt.
8. Copy `backend\.env.example` to `backend\.env` and set your own password and PDB service. The API also requires the expected PDB/schema names and refuses DBA/operator sessions or accounts without an enabled employee mapping and `LT_EMPLOYEE`. Run `npm ci` and `npm run dev` from `backend\`; in another terminal run the same commands from `frontend\`. Open `http://localhost:5173`; check `http://127.0.0.1:4000/api/health` for the connected PDB/user. Never commit `.env`.
9. With the API and PDB running, run `node tests\06_phase6_api_policy_test.mjs` and `node tests\07_phase6_api_order_test.mjs` from the repository root. The tests verify denied-and-audited writes on weekdays/holidays; the successful order/payment workflow requires a non-holiday weekend. Review SQL output and rerun relevant tests on your own PDB.

### Innovation — interactive laundry operations dashboard

The innovation is a live **React + Express + node-oracledb user interface** connected to the project Oracle PDB, not a mock-up. It displays the PDB/database user, operational orders, customer/service/claim data and dashboard summaries; users can register customers, create orders, record payments, change status, collect eligible orders and file damage claims. The API uses bind variables for request values and calls database PL/SQL for core order/payment/collection operations. Its dedicated `LT_API_USER` is mapped to the Phase VI employee policy; the API refuses DBA/operator accounts, wrong PDBs and unmapped users. Tool versions and setup are documented in [`innovation/README.md`](innovation/README.md); canonical source is [`frontend/src/App.jsx`](frontend/src/App.jsx), [`backend/src/server.js`](backend/src/server.js) and [`backend/src/db.js`](backend/src/db.js). Current configured-PDB evidence is in [`screenshots/phase7_live_dashboard.png`](screenshots/phase7_live_dashboard.png) and [`screenshots/phase7_api_health.png`](screenshots/phase7_api_health.png); earlier Phase VI captures are retained as historical evidence.

The Phase 0 proposal named Oracle APEX; the implementation changed to React and Express. Explain the actual reason for this tool change before the final presentation.

**Security boundary:** the provisioned API login is a non-DBA employee account, registered in `PHASE6_EMPLOYEE_USERS`; triggers therefore deny its weekday/holiday DML and log the denial. Per-connection checks verify the account, expected PDB, employee role and own-user mapping before serving API data. Fixed API routes use bind variables and call PL/SQL for order/payment/status/collection rules. The UI remains a localhost capstone app without end-user authentication; use authenticated identities and tighter object-level grants before any network deployment.

### Data pipeline, challenges and future work

The complete 8-stage flow is in [`docs/pipeline/data_pipeline.png`](docs/pipeline/data_pipeline.png): Kaggle source/raw CSV → quality audit and UNF-to-3NF design → Oracle PDB/tablespaces → SQL*Loader staging and cleaning → PL/SQL workflows/analytics → weekday/holiday rules and audit → live UI/API → reports and operator decisions. See [dataset quality counts](data/dataset_card.md), [normalization and source mappings](docs/design/normalization.md), the [Phase VI report PDF](docs/phase6_report.pdf) and its [editable Markdown source](docs/phase6_report.md).

**Challenges and responses:** the source contained five nonnumeric `Revenue` values, missing pickup dates, isolated missing category values and inconsistent service labels. The raw CSV was preserved; staging retained source values as text; Phase IV cleaning normalized known label variants and dates, defaulted allowed unknown categories, and recomputed five invalid revenues. The schema separates order headers, service lines and payment/collection events to reach 3NF. Another challenge was distinguishing trigger-policy denials from privilege failures: triggers audit mapped employee policy decisions, while Oracle unified auditing captures failures such as missing DML grants. The first local API configuration used an unmapped administrator account, which bypassed the employee trigger policy; Phase VII addresses this with a dedicated mapped non-DBA account and per-connection checks. The account's inherited operational DML grants and the unauthenticated local UI remain deployment limitations.

**Future work:** add authenticated manager/employee identities and finer-grained database grants; add authorization and CSRF/rate-limit protections for deployment; add automated browser tests and more robust configuration; and consider alerts/SMS only after selecting a provider and obtaining consent. These changes would reduce risk and improve reliable daily use without moving business rules out of Oracle.

### Security demonstration and live defence

For the exam, show on your own PDB: (1) the API's mapped employee weekday/holiday DML denial with a clear message and surviving `DENIED` audit row, (2) a user without DML privilege rejected by Oracle, (3) injection-shaped input treated as literal data because SQL values are bound, and (4) the API health response showing the real PDB and `LT_API_USER`. Explain that API credentials must remain private and the UI is local-only without end-user authentication. Code and queries: [`plsql/triggers/`](plsql/triggers/), [`tests/02_phase6_sql_injection.sql`](tests/02_phase6_sql_injection.sql), [`tests/03_phase6_privilege_test.sql`](tests/03_phase6_privilege_test.sql), [`queries/phase6_audit_log.sql`](queries/phase6_audit_log.sql).

Suggested live demo sequence: open the repository/README → connect and show the PDB → run one procedure and one function → attempt a denied action and inspect the audit row → switch to the live UI → explain the pipeline and any code the instructor selects. The PDB and user shown must be your own live connection.

### Final presentation and submission

The final deck is [`B_20252SEN390_Honorine_LaundryTrack_presentation.pptx`](docs/presentation/B_20252SEN390_Honorine_LaundryTrack_presentation.pptx), ten slides, with the pipeline diagram on slide 9 and a live-demo cue on slide 8. Submit it with the GitHub link to **eric.maniraguha@auca.ac.rw** before the exam and upload it under `docs/presentation/`. The remaining personal tasks are the email, the non-holiday-weekend success-path test, confirming the repository naming convention, and rehearsing the live defence.

### References (APA)

- Oracle. (n.d.). *Oracle Database PL/SQL Language Reference (21c).* https://docs.oracle.com/en/database/oracle/oracle-database/21/lnpls/
- Oracle. (n.d.). *node-oracledb documentation.* https://node-oracledb.readthedocs.io/en/latest/
- Uchegbu, U. (n.d.). *Mr Klean laundry business analytics dataset* [Data set]. Kaggle. https://www.kaggle.com/datasets/uzedkitchen/mr-klean-laundry-business-analytics-dataset

### Final submission checklist

- [x] README and Phase VII links updated.
- [x] Innovation setup/security notes added; local credential file is ignored.
- [x] Editable pipeline source and PNG created.
- [x] Final presentation contains exactly 10 slides.
- [x] Added a non-DBA mapped API account provisioning script and connection guards; verified the configured PDB health response and API weekday-denial/audit path as `LT_API_USER`.
- [ ] Run `database/setup/07_create_api_user.sql` and configure `backend/.env` on any fresh target PDB; the current local PDB was provisioned and tested.
- [x] Added the supplied public GitHub URL to this README and slide 1.
- [ ] Publish the current project contents to the GitHub repository and verify the uploaded files.
- [ ] Confirm whether the existing GitHub repository name must be changed to the required `firstname_studentID_projectShortName` pattern before submission.
- [x] Captured current live-PDB dashboard and API-health screenshots; regenerated the Phase VI report PDF with Phase VII security updates.
- [ ] Confirm `backend/.env` is untracked after publishing; run the successful API order/payment branch on a non-holiday weekend.
- [ ] Resolve the Kaggle 1,000-record listing versus the local 550-row CSV; explain the dataset and innovation-tool changes from Phase 0.
- [ ] Complete the research log: read and verify sources, add the dataset reference, and finish the required source count and APA details.
- [ ] Email the deck and GitHub URL before the exam; rehearse the live demo and code defence.
