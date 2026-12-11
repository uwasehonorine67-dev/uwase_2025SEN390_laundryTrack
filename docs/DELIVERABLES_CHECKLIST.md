# Assignment and capstone deliverables tracker

## Assignment Tasks 1–6
- [x] Task 1 PDB creation script, open/read-write and save state
- [x] Task 2 admin account / DBA grant and connection verification query
- [x] Task 3 data, index and temporary tablespace definitions; defaults/quota
- [x] Task 4 ARCHIVELOG check and CDB/PDB explanation; optional local-only commands commented
- [x] Task 5 EM Express HTTPS-port script and SQL Developer DBA fallback guide
- [x] Task 6 verification query script
- [x] Run core setup, schema, and Phase IV–VI tests against the local Oracle 21c PDB; evidence is under `screenshots/`
- [x] Capture PDB, tablespace, load, test, audit, and live-innovation screenshots
- [ ] Regenerate `screenshots/05_verify_output.txt` (the current file is empty)
- [ ] Commit/push to student's GitHub repository

## Application
- [x] React + Tailwind app source and navigation/dashboard
- [x] Customer create/list UI
- [x] Order create/list UI
- [x] Status, payment and collection actions in order list
- [x] Claims create/list UI and API
- [x] Express API routes for customer, service, order, payment, collection, status, claims, daily income
- [x] Oracle schema, PL/SQL package, constraints, indexes and seed services
- [x] Test plan and setup instructions
- [x] Build the frontend and verify the live API health and weekday-denial/audit path against the local PDB
- [ ] Complete the full API/browser workflow checks against local Oracle
- [x] Validate the archive procedure with a test dataset
- [ ] Confirm the 12-month retention rule with the instructor
- [ ] SMS integration (provider credentials/service needed; not included)

**Truthful status:** core database and Phase V/VI tests have recorded local-PDB
evidence, and the Phase VII API health and policy-denial paths were verified
with `LT_API_USER`. Not all API/browser workflows are tested; the non-holiday
weekend API success path remains pending. GitHub publishing, a fresh verification
spool, email submission, and live-demo rehearsal remain outstanding.
