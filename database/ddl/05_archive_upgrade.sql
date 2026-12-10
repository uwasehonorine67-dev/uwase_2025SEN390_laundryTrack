
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE PACKAGE BODY laundrytrack_pkg AS
  FUNCTION order_total(p_order_id NUMBER) RETURN NUMBER IS
    v_total NUMBER;
  BEGIN
    SELECT NVL(SUM(quantity * unit_price_snapshot), 0)
      INTO v_total FROM order_items WHERE order_id = p_order_id;
    RETURN v_total;
  END;

  FUNCTION paid_total(p_order_id NUMBER) RETURN NUMBER IS
    v_paid NUMBER;
  BEGIN
    SELECT NVL(SUM(amount), 0) INTO v_paid
      FROM payments WHERE order_id = p_order_id;
    RETURN v_paid;
  END;

  FUNCTION balance_due(p_order_id NUMBER) RETURN NUMBER IS
  BEGIN
    RETURN GREATEST(order_total(p_order_id) - paid_total(p_order_id), 0);
  END;

  PROCEDURE record_payment(
    p_order_id NUMBER,
    p_amount NUMBER,
    p_method VARCHAR2,
    p_reference VARCHAR2 DEFAULT NULL
  ) IS
  BEGIN
    IF p_amount <= 0 THEN
      RAISE_APPLICATION_ERROR(-20001, 'Payment must be greater than zero.');
    END IF;
    IF p_amount > balance_due(p_order_id) THEN
      RAISE_APPLICATION_ERROR(-20002, 'Payment exceeds outstanding balance.');
    END IF;
    INSERT INTO payments(order_id, amount, payment_method, reference)
    VALUES (p_order_id, p_amount, UPPER(p_method), p_reference);
  END;

  PROCEDURE collect_order(
    p_order_id NUMBER,
    p_collected_by VARCHAR2 DEFAULT USER
  ) IS
    v_status orders.order_status%TYPE;
  BEGIN
    SELECT order_status INTO v_status
      FROM orders WHERE order_id = p_order_id FOR UPDATE;
    IF v_status <> 'READY' THEN
      RAISE_APPLICATION_ERROR(-20003, 'Only READY orders may be collected.');
    END IF;
    IF balance_due(p_order_id) <> 0 THEN
      RAISE_APPLICATION_ERROR(-20004, 'Outstanding balance must be zero before collection.');
    END IF;
    INSERT INTO collections(order_id, collected_by)
    VALUES (p_order_id, p_collected_by);
    UPDATE orders SET order_status = 'COLLECTED' WHERE order_id = p_order_id;
  END;

  PROCEDURE archive_old_orders(p_months NUMBER DEFAULT 12) IS
  BEGIN
    INSERT INTO order_archive (
      original_order_id, customer_id, order_date, due_date, order_status,
      notes, source_order_code, branch_id, branch_name_snapshot,
      district_snapshot, pickup_date, customer_type, total_expense
    )
    SELECT o.order_id, o.customer_id, o.order_date, o.due_date, o.order_status,
           o.notes, o.source_order_code, o.branch_id, b.branch_name,
           b.district, o.pickup_date, o.customer_type, o.total_expense
      FROM orders o
      LEFT JOIN branches b ON b.branch_id = o.branch_id
     WHERE o.order_date < ADD_MONTHS(SYSDATE, -p_months)
       AND o.order_status IN ('COLLECTED', 'CANCELLED');

    INSERT INTO order_archive_items
      SELECT oi.* FROM order_items oi
      JOIN orders o ON o.order_id = oi.order_id
     WHERE o.order_date < ADD_MONTHS(SYSDATE, -p_months)
       AND o.order_status IN ('COLLECTED', 'CANCELLED');
    INSERT INTO order_archive_payments
      SELECT p.* FROM payments p
      JOIN orders o ON o.order_id = p.order_id
     WHERE o.order_date < ADD_MONTHS(SYSDATE, -p_months)
       AND o.order_status IN ('COLLECTED', 'CANCELLED');
    INSERT INTO order_archive_collections
      SELECT c.* FROM collections c
      JOIN orders o ON o.order_id = c.order_id
     WHERE o.order_date < ADD_MONTHS(SYSDATE, -p_months)
       AND o.order_status IN ('COLLECTED', 'CANCELLED');
    INSERT INTO order_archive_status_history
      SELECT h.* FROM order_status_history h
      JOIN orders o ON o.order_id = h.order_id
     WHERE o.order_date < ADD_MONTHS(SYSDATE, -p_months)
       AND o.order_status IN ('COLLECTED', 'CANCELLED');
    INSERT INTO order_archive_damage_claims
      SELECT d.* FROM damage_claims d
      JOIN orders o ON o.order_id = d.order_id
     WHERE o.order_date < ADD_MONTHS(SYSDATE, -p_months)
       AND o.order_status IN ('COLLECTED', 'CANCELLED');

    DELETE FROM order_items
     WHERE order_id IN (
       SELECT order_id FROM orders
        WHERE order_date < ADD_MONTHS(SYSDATE, -p_months)
          AND order_status IN ('COLLECTED', 'CANCELLED')
     );
    DELETE FROM payments
     WHERE order_id IN (
       SELECT order_id FROM orders
        WHERE order_date < ADD_MONTHS(SYSDATE, -p_months)
          AND order_status IN ('COLLECTED', 'CANCELLED')
     );
    DELETE FROM collections
     WHERE order_id IN (
       SELECT order_id FROM orders
        WHERE order_date < ADD_MONTHS(SYSDATE, -p_months)
          AND order_status IN ('COLLECTED', 'CANCELLED')
     );
    DELETE FROM order_status_history
     WHERE order_id IN (
       SELECT order_id FROM orders
        WHERE order_date < ADD_MONTHS(SYSDATE, -p_months)
          AND order_status IN ('COLLECTED', 'CANCELLED')
     );
    DELETE FROM damage_claims
     WHERE order_id IN (
       SELECT order_id FROM orders
        WHERE order_date < ADD_MONTHS(SYSDATE, -p_months)
          AND order_status IN ('COLLECTED', 'CANCELLED')
     );
    DELETE FROM orders
     WHERE order_date < ADD_MONTHS(SYSDATE, -p_months)
       AND order_status IN ('COLLECTED', 'CANCELLED');
  END;

  PROCEDURE set_status(
    p_order_id NUMBER,
    p_new_status VARCHAR2,
    p_remarks VARCHAR2 DEFAULT NULL
  ) IS
    v_old orders.order_status%TYPE;
  BEGIN
    SELECT order_status INTO v_old
      FROM orders WHERE order_id = p_order_id FOR UPDATE;
    UPDATE orders SET order_status = UPPER(p_new_status)
     WHERE order_id = p_order_id;
  END;
END laundrytrack_pkg;
/
