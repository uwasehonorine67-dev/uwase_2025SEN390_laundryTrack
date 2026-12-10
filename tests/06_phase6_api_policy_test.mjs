// Student: Uwase Honorine
// Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
// Verify the mapped, non-DBA API account cannot bypass weekday/holiday policy.
import assert from 'node:assert/strict';
import { withConnection } from '../backend/src/db.js';

const api = process.env.LAUNDRYTRACK_API_URL || 'http://127.0.0.1:4000/api';

const result = await withConnection(async (connection) => {
  const { rows: [policy] } = await connection.execute(
    `SELECT CASE
              WHEN EXISTS (SELECT 1 FROM holidays WHERE holiday_date = TRUNC(SYSDATE))
                THEN 'HOLIDAY'
              WHEN TRUNC(SYSDATE) - TRUNC(SYSDATE, 'IW') BETWEEN 0 AND 4
                THEN 'WEEKDAY'
              ELSE 'WEEKEND'
            END AS DAY_TYPE,
            USER AS DB_USER
       FROM dual`
  );
  const { rows: [baseline] } = await connection.execute(
    `SELECT NVL(MAX(audit_id), 0) AS LAST_AUDIT_ID FROM vw_lt_api_audit`
  );
  const phone = `P6${Date.now()}`;
  let created = false;

  try {
    const response = await fetch(`${api}/customers`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        full_name: 'Phase VII mapped API policy test',
        phone,
        email: null
      })
    });
    const body = await response.json();
    created = response.status === 201;

    const { rows: [audit] } = await connection.execute(
      `SELECT result, client_identifier
         FROM vw_lt_api_audit
        WHERE audit_id > :baseline
          AND table_name = 'CUSTOMERS'
          AND operation = 'INSERT'
        ORDER BY audit_id DESC
        FETCH FIRST 1 ROW ONLY`,
      { baseline: baseline.LAST_AUDIT_ID }
    );
    assert.ok(audit, 'Expected a matching API audit event');
    assert.equal(audit.CLIENT_IDENTIFIER, 'LAUNDRYTRACK_API');

    if (policy.DAY_TYPE === 'WEEKEND') {
      assert.equal(response.status, 201, body.error || 'Weekend API insert should succeed');
      assert.equal(audit.RESULT, 'ALLOWED');
      return { dayType: policy.DAY_TYPE, result: audit.RESULT, dbUser: policy.DB_USER };
    }

    assert.equal(response.status, 403, body.error || 'Weekday/holiday API insert must be denied');
    assert.match(body.error, /blocked/i);
    assert.equal(audit.RESULT, 'DENIED');
    const { rows: [row] } = await connection.execute(
      `SELECT COUNT(*) AS ROW_COUNT FROM customers WHERE phone = :phone`,
      { phone }
    );
    assert.equal(row.ROW_COUNT, 0, 'Denied customer insert must not persist');
    return { dayType: policy.DAY_TYPE, result: audit.RESULT, dbUser: policy.DB_USER };
  } finally {
    if (created) {
      await connection.execute(`DELETE FROM customers WHERE phone = :phone`, { phone });
    }
  }
});

console.log(`PASS: mapped API user ${result.dbUser} was ${result.result} on ${result.dayType}; audit was verified.`);
