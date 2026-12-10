
SHOW CON_NAME;

-- Check the database archive log mode.
SELECT name,
       log_mode
FROM v$database;

PROMPT
PROMPT ARCHIVE LOG EXPLANATION:
PROMPT 1. ARCHIVELOG mode is configured at the CDB level.
PROMPT 2. PDBs share the redo log infrastructure of the CDB.
PROMPT 3. A PDB cannot independently enable ARCHIVELOG mode.
PROMPT 4. Changing the mode affects the entire CDB.
PROMPT 5. Changing it requires SYSDBA access and a restart in MOUNT mode.

PROMPT ==========================================
PROMPT ARCHIVE LOG CHECK COMPLETED
PROMPT ==========================================
