
-- Phase VI: display the PDB and recent API/audit evidence for screenshots.
SET PAGESIZE 60
SET LINESIZE 220
SET TRIMSPOOL ON

SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name,
       USER AS connected_user
  FROM dual;

SELECT audit_id,
       TO_CHAR(event_timestamp, 'YYYY-MM-DD HH24:MI:SS') AS event_time,
       db_username,
       table_name,
       operation,
       result,
       client_identifier,
       error_code,
       SUBSTR(error_message, 1, 90) AS message
  FROM dml_audit_log
 WHERE event_timestamp >= SYSTIMESTAMP - INTERVAL '1' DAY
   AND client_identifier = 'LAUNDRYTRACK_API'
 ORDER BY audit_id DESC
 FETCH FIRST 5 ROWS ONLY;

SELECT table_name,
       operation,
       result,
       COUNT(*) AS event_count
  FROM dml_audit_log
 WHERE event_timestamp >= SYSTIMESTAMP - INTERVAL '1' DAY
 GROUP BY table_name, operation, result
 ORDER BY table_name, operation, result;
