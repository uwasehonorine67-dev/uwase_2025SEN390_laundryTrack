// Student: Uwase Honorine
// Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
// Verify the API enforces the mapped employee policy and creates weekend orders atomically.
import assert from 'node:assert/strict';
import { withConnection } from '../backend/src/db.js';

const api = process.env.LAUNDRYTRACK_API_URL || 'http://127.0.0.1:4000/api';

async function readJson(response) {
  const text = await response.text();
  return text ? JSON.parse(text) : {};
}

async function request(path, options) {
  const response = await fetch(`${api}${path}`, options);
  return { response, body: await readJson(response) };
}

const { response: servicesResponse, body: services } = await request('/services');
assert.equal(servicesResponse.status, 200, 'Active services should load');
assert.ok(services.length, 'At least one active service is required');

const { rows: [calendar] } = await withConnection((connection) =>
  connection.execute(
    `SELECT CASE
              WHEN EXISTS (SELECT 1 FROM holidays WHERE holiday_date = TRUNC(SYSDATE))
                THEN 'HOLIDAY'
              WHEN TRUNC(SYSDATE) - TRUNC(SYSDATE, 'IW') BETWEEN 0 AND 4
                THEN 'WEEKDAY'
              ELSE 'WEEKEND'
            END AS DAY_TYPE
       FROM dual`
  )
);

if (calendar.DAY_TYPE !== 'WEEKEND') {
  const phone = `POL${Date.now()}`;
  const { rows: [baseline] } = await withConnection((connection) =>
    connection.execute(`SELECT NVL(MAX(audit_id), 0) AS LAST_AUDIT_ID FROM vw_lt_api_audit`)
  );
  const denied = await request('/customers', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      full_name: 'Phase VI API policy denial test',
      phone,
      email: null
    })
  });
  assert.equal(denied.response.status, 403, 'Mapped API writes must be denied on weekdays and holidays');
  assert.match(denied.body.error, /blocked/i);
  const { rows: [audit] } = await withConnection((connection) =>
    connection.execute(
      `SELECT result, client_identifier
         FROM vw_lt_api_audit
        WHERE audit_id > :baseline
          AND table_name = 'CUSTOMERS'
          AND operation = 'INSERT'
        ORDER BY audit_id DESC
        FETCH FIRST 1 ROW ONLY`,
      { baseline: baseline.LAST_AUDIT_ID }
    )
  );
  assert.ok(audit, 'The denied API action should remain in the audit log');
  assert.equal(audit.RESULT, 'DENIED');
  assert.equal(audit.CLIENT_IDENTIFIER, 'LAUNDRYTRACK_API');
  console.log(`PASS: API write denied and audited on ${calendar.DAY_TYPE}; successful order workflow runs on a non-holiday weekend.`);
} else {
const { rows: [baseline] } = await withConnection((connection) =>
  connection.execute(`SELECT NVL(MAX(audit_id), 0) AS LAST_AUDIT_ID FROM vw_lt_api_audit`)
);

const phone = `ORD${Date.now()}`;
let customerId;

try {
  const { response: customerResponse, body: customer } = await request('/customers', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      full_name: 'Phase VI order integration test',
      phone,
      email: null
    })
  });
  assert.equal(customerResponse.status, 201, `Test customer creation failed: ${customer.error || ''}`);
  customerId = customer.customer_id;

  const invalidOrder = await request('/orders', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      customer_id: customerId,
      due_date: null,
      items: [
        { service_id: services[0].SERVICE_ID, quantity: 1 },
        { service_id: 9876543210, quantity: 1 }
      ]
    })
  });
  assert.equal(invalidOrder.response.status, 400, 'An inactive or missing service should be rejected');

  const { rows: [afterRollback] } = await withConnection((connection) =>
    connection.execute(
      `SELECT COUNT(*) AS ORDER_COUNT FROM orders WHERE customer_id = :customer_id`,
      { customer_id: customerId }
    )
  );
  assert.equal(afterRollback.ORDER_COUNT, 0, 'A failed order must leave no partial order row');

  const { response: orderResponse, body: order } = await request('/orders', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      customer_id: customerId,
      due_date: null,
      items: [{ service_id: services[0].SERVICE_ID, quantity: 2 }]
    })
  });
  assert.equal(orderResponse.status, 201, `Order creation failed: ${order.error || ''}`);
  assert.ok(order.order_id, 'The API should return the created order ID');

  const { rows: [savedOrder] } = await withConnection((connection) =>
    connection.execute(
      `SELECT COUNT(DISTINCT o.order_id) AS ORDER_COUNT,
              COUNT(oi.order_item_id) AS ITEM_COUNT,
              MIN(oi.quantity) AS QUANTITY
         FROM orders o
         LEFT JOIN order_items oi ON oi.order_id = o.order_id
        WHERE o.order_id = :order_id`,
      { order_id: order.order_id }
    )
  );
  assert.equal(savedOrder.ORDER_COUNT, 1, 'The order should be saved');
  assert.equal(savedOrder.ITEM_COUNT, 1, 'The order should have its service line');
  assert.equal(savedOrder.QUANTITY, 2, 'The service quantity should be saved');

  const { rows: [audit] } = await withConnection((connection) =>
    connection.execute(
      `SELECT result, client_identifier
         FROM vw_lt_api_audit
        WHERE audit_id > :baseline
          AND table_name = 'ORDERS'
          AND operation = 'INSERT'
          AND client_identifier = 'LAUNDRYTRACK_API'
        ORDER BY audit_id DESC
        FETCH FIRST 1 ROW ONLY`,
      { baseline: baseline.LAST_AUDIT_ID }
    )
  );
  assert.ok(audit, 'The order insert should be audited');
  assert.equal(audit.RESULT, 'ALLOWED');

  console.log(`PASS: Order #${order.order_id} created with one service line; failed order rolled back; audit ${audit.RESULT}.`);
} finally {
  if (customerId) {
    await withConnection(async (connection) => {
      try {
        await connection.execute(
          `DELETE FROM order_items
            WHERE order_id IN (SELECT order_id FROM orders WHERE customer_id = :customer_id)`,
          { customer_id: customerId },
          { autoCommit: false }
        );
        await connection.execute(
          `DELETE FROM orders WHERE customer_id = :customer_id`,
          { customer_id: customerId },
          { autoCommit: false }
        );
        await connection.execute(
          `DELETE FROM customers WHERE customer_id = :customer_id`,
          { customer_id: customerId },
          { autoCommit: false }
        );
        await connection.commit();
      } catch (error) {
        await connection.rollback();
        throw error;
      }
    });
  }
}
}
