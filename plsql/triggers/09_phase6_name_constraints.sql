-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Replace generated NOT NULL names on Phase VI tables with stable names.
WHENEVER SQLERROR EXIT SQL.SQLCODE

DECLARE
  l_constraint_name VARCHAR2(30);
BEGIN
  FOR r IN (
    SELECT c.table_name, c.constraint_name, cc.column_name
      FROM user_constraints c
      JOIN user_cons_columns cc
        ON cc.constraint_name = c.constraint_name
       AND cc.table_name = c.table_name
     WHERE c.generated = 'GENERATED NAME'
       AND c.constraint_type = 'C'
       AND c.search_condition_vc LIKE '%IS NOT NULL%'
       AND c.table_name IN ('HOLIDAYS', 'PHASE6_EMPLOYEE_USERS', 'DML_AUDIT_LOG')
  ) LOOP
    l_constraint_name :=
      CASE r.table_name || '.' || r.column_name
        WHEN 'HOLIDAYS.HOLIDAY_DATE' THEN 'NN_HOLIDAYS_HOLIDAY_DATE'
        WHEN 'HOLIDAYS.HOLIDAY_NAME' THEN 'NN_HOLIDAYS_HOLIDAY_NAME'
        WHEN 'HOLIDAYS.CREATED_BY' THEN 'NN_HOLIDAYS_CREATED_BY'
        WHEN 'HOLIDAYS.CREATED_AT' THEN 'NN_HOLIDAYS_CREATED_AT'
        WHEN 'PHASE6_EMPLOYEE_USERS.DB_USERNAME' THEN 'NN_EMPLOYEE_USERS_DB_USERNAME'
        WHEN 'PHASE6_EMPLOYEE_USERS.ENABLED' THEN 'NN_EMPLOYEE_USERS_ENABLED'
        WHEN 'PHASE6_EMPLOYEE_USERS.CREATED_AT' THEN 'NN_EMPLOYEE_USERS_CREATED_AT'
        WHEN 'DML_AUDIT_LOG.AUDIT_ID' THEN 'NN_DAL_AUDIT_ID'
        WHEN 'DML_AUDIT_LOG.DB_USERNAME' THEN 'NN_DAL_DB_USERNAME'
        WHEN 'DML_AUDIT_LOG.EVENT_TIMESTAMP' THEN 'NN_DAL_EVENT_TIMESTAMP'
        WHEN 'DML_AUDIT_LOG.TABLE_NAME' THEN 'NN_DAL_TABLE_NAME'
        WHEN 'DML_AUDIT_LOG.OPERATION' THEN 'NN_DAL_OPERATION'
        WHEN 'DML_AUDIT_LOG.RESULT' THEN 'NN_DAL_RESULT'
        WHEN 'DML_AUDIT_LOG.BUSINESS_DATE' THEN 'NN_DAL_BUSINESS_DATE'
        WHEN 'DML_AUDIT_LOG.AFFECTED_ROWS' THEN 'NN_DAL_AFFECTED_ROWS'
        ELSE NULL
      END;

    IF l_constraint_name IS NULL THEN
      RAISE_APPLICATION_ERROR(
        -20065,
        'No stable constraint name is defined for ' ||
          r.table_name || '.' || r.column_name
      );
    END IF;

    EXECUTE IMMEDIATE
      'ALTER TABLE ' || DBMS_ASSERT.SIMPLE_SQL_NAME(r.table_name) ||
      ' RENAME CONSTRAINT ' ||
      DBMS_ASSERT.SIMPLE_SQL_NAME(r.constraint_name) ||
      ' TO ' || DBMS_ASSERT.SIMPLE_SQL_NAME(l_constraint_name);
  END LOOP;
END;
/
