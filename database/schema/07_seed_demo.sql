-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Optional demo fixtures; do not rerun against an already seeded database.

INSERT INTO customers(full_name,phone,email) VALUES('Demo Customer','0780000000','demo@example.test');
INSERT INTO orders(customer_id,due_date,order_status,notes)
SELECT customer_id, SYSDATE+2, 'IN_PROGRESS', 'Demo/test order' FROM customers WHERE phone='0780000000';
INSERT INTO order_items(order_id,service_id,quantity,unit_price_snapshot)
SELECT (SELECT MAX(order_id) FROM orders),
       (SELECT service_id FROM services WHERE service_name='Wash & Iron'), 2, 1500 FROM dual;
COMMIT;
