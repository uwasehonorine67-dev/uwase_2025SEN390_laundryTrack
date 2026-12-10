
ALTER SESSION SET CONTAINER =
    b_20252sen390_honorine_lt_db;


GRANT DBA TO honorine_admin;

-- Unlock the administrator account.
ALTER USER honorine_admin ACCOUNT UNLOCK;

-- Verify the user.
SELECT username,
       account_status,
       default_tablespace,
       temporary_tablespace
FROM dba_users
WHERE username = 'HONORINE_ADMIN';

-- Verify DBA role.
SELECT granted_role
FROM dba_role_privs
WHERE grantee = 'HONORINE_ADMIN';
