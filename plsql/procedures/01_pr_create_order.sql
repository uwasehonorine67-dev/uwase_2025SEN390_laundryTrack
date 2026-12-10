-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Create an order and its first price-snapshotted service line atomically.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE PROCEDURE pr_create_order (
  p_customer_id IN customers.customer_id%TYPE,
  p_service_id IN services.service_id%TYPE,
  p_quantity IN order_items.quantity%TYPE,
  p_due_date IN orders.due_date%TYPE,
  p_notes IN orders.notes%TYPE,
  p_order_id OUT orders.order_id%TYPE
)
IS
  l_customer_id customers.customer_id%TYPE;
  l_unit_price services.current_price%TYPE;
  e_check_violation EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_check_violation, -2290);
  e_foreign_key_violation EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_foreign_key_violation, -2291);
BEGIN
  SAVEPOINT p5_create_order_start;
  p_order_id := NULL;

  IF p_customer_id IS NULL THEN
    RAISE_APPLICATION_ERROR(-20110, 'Select a customer for the order.');
  END IF;
  IF p_service_id IS NULL THEN
    RAISE_APPLICATION_ERROR(-20111, 'Select a service for the order.');
  END IF;
  IF p_quantity IS NULL OR p_quantity <= 0 THEN
    RAISE_APPLICATION_ERROR(-20112, 'Order quantity must be greater than zero.');
  END IF;

  BEGIN
    SELECT customer_id
      INTO l_customer_id
      FROM customers
     WHERE customer_id = p_customer_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20113, 'The selected customer does not exist.');
  END;

  INSERT INTO orders (customer_id, due_date, notes)
  VALUES (l_customer_id, p_due_date, p_notes)
  RETURNING order_id INTO p_order_id;

  SELECT current_price
    INTO l_unit_price
    FROM services
   WHERE service_id = p_service_id
     AND active = 'Y';

  INSERT INTO order_items
    (order_id, service_id, quantity, unit_price_snapshot)
  VALUES
    (p_order_id, p_service_id, p_quantity, l_unit_price);
EXCEPTION
  WHEN e_check_violation THEN
    ROLLBACK TO p5_create_order_start;
    RAISE_APPLICATION_ERROR(-20114, 'The order contains a value rejected by a data rule.');
  WHEN e_foreign_key_violation THEN
    ROLLBACK TO p5_create_order_start;
    RAISE_APPLICATION_ERROR(-20115, 'The selected customer or service no longer exists.');
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO p5_create_order_start;
    RAISE_APPLICATION_ERROR(-20116, 'The selected service is missing or inactive.');
  WHEN OTHERS THEN
    ROLLBACK TO p5_create_order_start;
    RAISE;
END;
/
SHOW ERRORS PROCEDURE pr_create_order
