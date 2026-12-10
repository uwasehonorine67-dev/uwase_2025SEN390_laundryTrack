
-- Review DML attempts rejected before a table trigger can run.
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

SELECT event_timestamp,
       dbusername,
       action_name,
       object_schema,
       object_name,
       return_code,
       unified_audit_policies,
       sql_text
  FROM unified_audit_trail
 WHERE return_code <> 0
   AND object_schema = 'HONORINE_ADMIN'
   AND object_name = 'CUSTOMERS'
 ORDER BY event_timestamp DESC
 FETCH FIRST 20 ROWS ONLY;
