-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Phase VI: holiday calendar, employee registry, and durable DML audit log.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE TABLE holidays (
  holiday_date DATE CONSTRAINT nn_holidays_holiday_date NOT NULL,
  holiday_name VARCHAR2(120) CONSTRAINT nn_holidays_holiday_name NOT NULL,
  created_by VARCHAR2(128) DEFAULT USER
    CONSTRAINT nn_holidays_created_by NOT NULL,
  created_at TIMESTAMP DEFAULT SYSTIMESTAMP
    CONSTRAINT nn_holidays_created_at NOT NULL,
  CONSTRAINT pk_holidays PRIMARY KEY (holiday_date)
    USING INDEX TABLESPACE laundrytrack_idx ENABLE VALIDATE,
  CONSTRAINT ck_holidays_midnight CHECK (holiday_date = TRUNC(holiday_date))
    ENABLE VALIDATE
) TABLESPACE laundrytrack_data;

CREATE TABLE phase6_employee_users (
  db_username VARCHAR2(128) CONSTRAINT nn_employee_users_db_username NOT NULL,
  enabled CHAR(1) DEFAULT 'Y' CONSTRAINT nn_employee_users_enabled NOT NULL,
  created_at TIMESTAMP DEFAULT SYSTIMESTAMP
    CONSTRAINT nn_employee_users_created_at NOT NULL,
  CONSTRAINT pk_phase6_employee_users PRIMARY KEY (db_username)
    USING INDEX TABLESPACE laundrytrack_idx ENABLE VALIDATE,
  CONSTRAINT ck_phase6_employee_enabled CHECK (enabled IN ('Y', 'N'))
    ENABLE VALIDATE
) TABLESPACE laundrytrack_data;

CREATE TABLE dml_audit_log (
  audit_id NUMBER GENERATED ALWAYS AS IDENTITY
    CONSTRAINT nn_dal_audit_id NOT NULL,
  db_username VARCHAR2(128) CONSTRAINT nn_dal_db_username NOT NULL,
  event_timestamp TIMESTAMP DEFAULT SYSTIMESTAMP
    CONSTRAINT nn_dal_event_timestamp NOT NULL,
  table_name VARCHAR2(30) CONSTRAINT nn_dal_table_name NOT NULL,
  operation VARCHAR2(6) CONSTRAINT nn_dal_operation NOT NULL,
  result VARCHAR2(7) CONSTRAINT nn_dal_result NOT NULL,
  business_date DATE CONSTRAINT nn_dal_business_date NOT NULL,
  holiday_name VARCHAR2(120),
  affected_rows NUMBER(10) DEFAULT 0
    CONSTRAINT nn_dal_affected_rows NOT NULL,
  error_code NUMBER,
  error_message VARCHAR2(1000),
  client_identifier VARCHAR2(64),
  CONSTRAINT pk_dml_audit_log PRIMARY KEY (audit_id)
    USING INDEX TABLESPACE laundrytrack_idx ENABLE VALIDATE,
  CONSTRAINT ck_dml_audit_operation CHECK
    (operation IN ('INSERT', 'UPDATE', 'DELETE')) ENABLE VALIDATE,
  CONSTRAINT ck_dml_audit_result CHECK
    (result IN ('ALLOWED', 'DENIED')) ENABLE VALIDATE,
  CONSTRAINT ck_dml_audit_rows CHECK (affected_rows >= 0) ENABLE VALIDATE
) TABLESPACE laundrytrack_data;

CREATE INDEX idx_dml_audit_event
  ON dml_audit_log (event_timestamp, db_username)
  TABLESPACE laundrytrack_idx;

CREATE ROLE lt_employee;
CREATE ROLE lt_auditor;

GRANT SELECT ON holidays TO lt_employee;
GRANT SELECT, INSERT, UPDATE, DELETE ON branches TO lt_employee;
GRANT SELECT, INSERT, UPDATE, DELETE ON customers TO lt_employee;
GRANT SELECT, INSERT, UPDATE, DELETE ON services TO lt_employee;
GRANT SELECT, INSERT, UPDATE, DELETE ON orders TO lt_employee;
GRANT SELECT, INSERT, UPDATE, DELETE ON order_items TO lt_employee;
GRANT SELECT, INSERT, UPDATE, DELETE ON payments TO lt_employee;
GRANT SELECT, INSERT, UPDATE, DELETE ON collections TO lt_employee;
GRANT SELECT, INSERT, UPDATE, DELETE ON order_status_history TO lt_employee;
GRANT SELECT, INSERT, UPDATE, DELETE ON damage_claims TO lt_employee;

GRANT SELECT ON holidays TO lt_auditor;
GRANT SELECT ON dml_audit_log TO lt_auditor;
