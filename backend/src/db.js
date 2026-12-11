// Student: Uwase Honorine | Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
import oracledb from 'oracledb';
import dotenv from 'dotenv';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

dotenv.config({ path: resolve(dirname(fileURLToPath(import.meta.url)), '../.env') });

oracledb.outFormat = oracledb.OUT_FORMAT_OBJECT;
oracledb.autoCommit = true;

export async function withConnection(fn) {
  const expectedUser = process.env.ORACLE_USER?.trim().toUpperCase();
  const expectedPdb = process.env.ORACLE_PDB_NAME?.trim().toUpperCase();
  const schema = process.env.ORACLE_SCHEMA?.trim().toUpperCase();
  if (!expectedUser) throw new Error('ORACLE_USER must be configured for the API.');
  if (!expectedPdb) throw new Error('ORACLE_PDB_NAME must be configured for the API.');
  if (!schema || !/^[A-Z][A-Z0-9_$#]{0,127}$/.test(schema)) {
    throw new Error('ORACLE_SCHEMA must be a valid unquoted Oracle schema name.');
  }

  const connection = await oracledb.getConnection({
    user: process.env.ORACLE_USER,
    password: process.env.ORACLE_PASSWORD,
    connectString: process.env.ORACLE_CONNECT_STRING
  });
  try {
    await connection.execute(`ALTER SESSION SET CURRENT_SCHEMA = ${schema}`);
    const { rows: [identity] } = await connection.execute(
      `SELECT USER AS DB_USER,
              SYS_CONTEXT('USERENV', 'CON_NAME') AS PDB,
              (SELECT COUNT(*) FROM SESSION_ROLES
                WHERE ROLE IN ('DBA', 'PDB_DBA', 'SYSDBA', 'SYSOPER')) AS ELEVATED_ROLES,
              (SELECT COUNT(*) FROM SESSION_ROLES
                WHERE ROLE = 'LT_EMPLOYEE') AS EMPLOYEE_ROLE,
              (SELECT COUNT(*) FROM ${schema}.VW_LT_CURRENT_EMPLOYEE_POLICY
                WHERE ENABLED = 'Y') AS MAPPED_EMPLOYEE
         FROM dual`
    );
    if (identity.DB_USER !== expectedUser) {
      throw new Error(`Connected database user ${identity.DB_USER} does not match ORACLE_USER.`);
    }
    if (identity.PDB !== expectedPdb) {
      throw new Error(`Connected to PDB ${identity.PDB}; expected ORACLE_PDB_NAME ${expectedPdb}.`);
    }
    if (Number(identity.ELEVATED_ROLES) > 0) {
      throw new Error('The LaundryTrack API refuses database accounts with DBA or operator roles.');
    }
    if (Number(identity.EMPLOYEE_ROLE) !== 1 || Number(identity.MAPPED_EMPLOYEE) !== 1) {
      throw new Error('The API account must have LT_EMPLOYEE and an enabled Phase VI employee mapping.');
    }

    await connection.execute(
      `BEGIN DBMS_SESSION.SET_IDENTIFIER(:clientIdentifier); END;`,
      { clientIdentifier: 'LAUNDRYTRACK_API' }
    );
    return await fn(connection);
  }
  finally { await connection.close(); }
}
