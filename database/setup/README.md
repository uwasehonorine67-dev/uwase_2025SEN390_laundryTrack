# Oracle assignment setup guide

**Student:** Uwase Honorine | **ID:** 20252SEN390 | **Group:** B | **Project:** LaundryTrack

PDB: `b_20252sen390_honorine_lt_db` (29 characters); PDB admin: `honorine_admin`; EM Express HTTPS port: `5590`. Set a new private password when prompted by `01_create_pdb.sql`; never save it in this repository.

## Order of work
1. Connect as SYSDBA in `CDB$ROOT`; check `DB_CREATE_FILE_DEST`. Run `01_create_pdb.sql` (requires OMF or edited FILE_NAME_CONVERT).
2. Run `02_create_user.sql` with container switch. Verify the admin connection in SQL Developer/SQL*Plus.
3. Run `03_tablespaces.sql` in the PDB. If OMF is disabled, specify physical file paths in the CREATE statements.
4. Run `04_archive_log.sql` from CDB root. This is a check only. Do not enable archive mode on shared lab systems.
5. Run `06_em_express.sql` as SYSDBA. If EM Express isn't available, use SQL Developer's DBA panel; instructions in `docs/ORACLE_TASKS_GUIDE.md`.
6. Run `05_verify.sql` and spool results to `screenshots/05_verify_output.txt`. The checked-in transcript is currently empty, so generate a fresh transcript and capture the final verification output before submission.
7. For the application schema, connect as `honorine_admin` to the PDB service and run `database/schema/06_create_schema.sql`, then optional seed `07_seed_demo.sql`.

SQL*Plus spool example (edit file path):
`SPOOL C:\LaundryTrack\screenshots\verification.txt`
`@C:\LaundryTrack\database\setup\05_verify.sql`
`SPOOL OFF`

The repository includes screenshots and SQL transcripts from the project's
local PDB setup and tests. A fresh installation still needs to run these
environment-dependent scripts and capture its own verification evidence.
Follow the troubleshooting guide if Oracle services or SQL*Plus are missing.
