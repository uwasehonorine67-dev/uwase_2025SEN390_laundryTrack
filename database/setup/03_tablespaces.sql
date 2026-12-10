

ALTER SESSION SET CONTAINER =
    b_20252sen390_honorine_lt_db;

-- DATA TABLESPACE: 100 MB, next 10 MB, max 1 GB.
CREATE TABLESPACE laundrytrack_data
    DATAFILE SIZE 100M
    AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

-- INDEX TABLESPACE: 50 MB, next 10 MB, max 500 MB.
CREATE TABLESPACE laundrytrack_idx
    DATAFILE SIZE 50M
    AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- TEMPORARY TABLESPACE: 50 MB, next 10 MB, max 500 MB.
CREATE TEMPORARY TABLESPACE laundrytrack_temp
    TEMPFILE SIZE 50M
    AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Set administrator's default tablespace.
ALTER USER honorine_admin
    DEFAULT TABLESPACE laundrytrack_data;

-- Set administrator's temporary tablespace.
ALTER USER honorine_admin
    TEMPORARY TABLESPACE laundrytrack_temp;

-- Give unlimited quota on data tablespace.
ALTER USER honorine_admin
    QUOTA UNLIMITED ON laundrytrack_data;

-- Give unlimited quota on index tablespace.
ALTER USER honorine_admin
    QUOTA UNLIMITED ON laundrytrack_idx;

-- Verify tablespaces.
SELECT tablespace_name,
       contents,
       status
FROM dba_tablespaces
WHERE tablespace_name LIKE 'LAUNDRYTRACK%'
ORDER BY tablespace_name;

-- Verify administrator tablespace settings.
SELECT username,
       default_tablespace,
       temporary_tablespace
FROM dba_users
WHERE username = 'HONORINE_ADMIN';
