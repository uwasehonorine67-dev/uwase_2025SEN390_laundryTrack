
SET VERIFY OFF
ACCEPT API_USER_PASSWORD CHAR PROMPT 'Enter a private password for LT_API_USER: ' HIDE

CREATE USER lt_api_user
  IDENTIFIED BY "&&API_USER_PASSWORD"
  DEFAULT TABLESPACE laundrytrack_data
  TEMPORARY TABLESPACE laundrytrack_temp;

GRANT CREATE SESSION TO lt_api_user;
GRANT lt_employee TO lt_api_user;

CREATE OR REPLACE VIEW vw_lt_current_employee_policy AS
SELECT db_username, enabled
  FROM phase6_employee_users
 WHERE db_username = SYS_CONTEXT('USERENV', 'SESSION_USER');

CREATE OR REPLACE VIEW vw_lt_api_audit AS
SELECT audit_id, db_username, event_timestamp, table_name, operation,
       result, affected_rows, error_code, error_message, client_identifier
  FROM dml_audit_log
 WHERE db_username = SYS_CONTEXT('USERENV', 'SESSION_USER');

GRANT SELECT ON vw_lt_current_employee_policy TO lt_employee;
GRANT SELECT ON vw_lt_api_audit TO lt_employee;
GRANT EXECUTE ON laundrytrack_pkg TO lt_employee;
GRANT EXECUTE ON pr_create_order TO lt_employee;

INSERT INTO phase6_employee_users (db_username, enabled)
VALUES ('LT_API_USER', 'Y');

COMMIT;
