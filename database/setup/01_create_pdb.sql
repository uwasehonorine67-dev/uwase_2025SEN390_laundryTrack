
SET VERIFY OFF
SHOW CON_NAME;

-- Check Oracle Managed Files configuration.
SHOW PARAMETER db_create_file_dest;

-- Create the LaundryTrack PDB.
CREATE PLUGGABLE DATABASE b_20252sen390_honorine_lt_db
    ADMIN USER honorine_admin
    IDENTIFIED BY "&&PDB_ADMIN_PASSWORD"
    ROLES = (DBA);

-- Open the PDB.
ALTER PLUGGABLE DATABASE b_20252sen390_honorine_lt_db
    OPEN READ WRITE;

-- Save the open state.
ALTER PLUGGABLE DATABASE b_20252sen390_honorine_lt_db
    SAVE STATE;

-- Verify PDB creation.
SELECT name, open_mode
FROM v$pdbs
WHERE name = 'B_20252SEN390_HONORINE_LT_DB';
