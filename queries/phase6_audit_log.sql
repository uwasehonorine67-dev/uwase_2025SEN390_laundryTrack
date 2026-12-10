
-- Review allowed and denied business-table DML attempts.
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

SELECT audit_id,
       db_username,
       event_timestamp,
       table_name,
       operation,
       result,
       business_date,
       holiday_name,
       affected_rows,
       error_code,
       error_message,
       client_identifier
  FROM dml_audit_log
 ORDER BY audit_id DESC
 FETCH FIRST 100 ROWS ONLY;
