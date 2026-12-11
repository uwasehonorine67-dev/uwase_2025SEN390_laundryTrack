# Oracle assignment Tasks 1–6: run and evidence guide

## Naming
PDB `b_20252sen390_honorine_lt_db` (29 characters); admin `honorine_admin`; port 5590. Set a private password locally; do not put it in a script, screenshot, or repository.

## Run scripts
Use SQL Developer or SQL*Plus. Scripts 01 and 04 are CDB-root/SYSDBA operations. Scripts 02, 03 and 06 must execute with the target PDB selected (script 02 switches container; 03 switches container; 06 port setting is CDB-level). Script 05 checks CDB and then switches to PDB. Review `database/setup/README.md` first. Run sequentially and save output.

### Task 1
After script 01, verify `SELECT name,open_mode FROM v$pdbs`. Open read-write and save state are in the script.

### Task 2
Connect to the service `localhost:1521/b_20252sen390_honorine_lt_db` as `honorine_admin` using the password you set locally. Capture the SQL Developer connection and query result showing `USER` and `CON_NAME`, without exposing the password.

### Task 3
The scripts set requested size/autoextend/max and admin defaults/temp/quota. Verify actual physical datafiles. OMF must be enabled or use explicit valid file paths.

### Task 4
Check `V$DATABASE.LOG_MODE` in root. Script contains a 4-line explanation. The optional local-only mode-change commands are commented. Never change shared lab server archive mode.

### Task 5
Try `https://localhost:5590/em` after running `06_em_express.sql`. Oracle 21c XE may not provide EM Express depending on build. If unavailable, in SQL Developer connect as `honorine_admin` to the PDB, open View > DBA, add the connection, then inspect Tablespaces and Users. Capture screenshots showing PDB, account, tablespaces and date/time.

### Task 6
Run `05_verify.sql`. It verifies PDB open mode, archive mode, admin default/temp tablespaces, datafiles/tempfiles sizes, autoextend, max size and quotas. Spool text output as evidence and capture screenshots.

## Evidence list
- `01_pdb_open.png` — PDB name and READ WRITE mode.
- `02_admin_connection.png` — admin login/connected user and PDB service.
- `03_tablespaces.png` — all three tablespaces and their attributes.
- `04_archive_log.png` — CDB archive log mode.
- `05_verify_output.txt` and/or `05_verify_output.png` — verification output.
- `06_em_express_or_dba.png` — EM Express or SQL Developer DBA tablespace view.

These screenshots are intentionally not supplied: evidence must show your actual machine and database, not fabricated results.
