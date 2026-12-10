-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Verify batched archive movement, child preservation and atomic rollback.
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET SERVEROUTPUT ON

DECLARE
  l_customer_id customers.customer_id%TYPE;
  l_service_id services.service_id%TYPE;
  l_order_id orders.order_id%TYPE;
  l_item_id order_items.order_item_id%TYPE;
  l_archived_count PLS_INTEGER;
  l_count PLS_INTEGER;

  PROCEDURE assert_equal (
    p_label IN VARCHAR2,
    p_expected IN PLS_INTEGER,
    p_actual IN PLS_INTEGER
  )
  IS
  BEGIN
    IF p_expected <> p_actual THEN
      RAISE_APPLICATION_ERROR(
        -20230,
        p_label || ' expected=' || p_expected || ', actual=' || p_actual
      );
    END IF;
    DBMS_OUTPUT.PUT_LINE(
      'PASS ' || p_label || ': expected=' || p_expected || ', actual=' || p_actual
    );
  END assert_equal;
BEGIN
  SAVEPOINT p5_archive_tests_start;

  INSERT INTO customers (customer_code, full_name)
  VALUES ('P5A' || SUBSTR(RAWTOHEX(SYS_GUID()), 1, 24), 'Archive Test Customer')
  RETURNING customer_id INTO l_customer_id;
  SELECT MIN(service_id) INTO l_service_id FROM services;

  INSERT INTO orders (customer_id, order_date, order_status, customer_type)
  VALUES (l_customer_id, ADD_MONTHS(SYSTIMESTAMP, -1201), 'COLLECTED', 'UNKNOWN')
  RETURNING order_id INTO l_order_id;
  INSERT INTO order_items (order_id, service_id, quantity, unit_price_snapshot)
  VALUES (l_order_id, l_service_id, 1, 1)
  RETURNING order_item_id INTO l_item_id;
  INSERT INTO payments (order_id, amount, payment_method)
  VALUES (l_order_id, 1, 'CASH');
  INSERT INTO collections (order_id, collected_by)
  VALUES (l_order_id, 'Phase V Archive Test');
  INSERT INTO order_status_history (order_id, old_status, new_status, remarks)
  VALUES (l_order_id, 'READY', 'COLLECTED', 'Archive test fixture');
  INSERT INTO damage_claims
    (order_id, item_description, claim_details, compensation_amount, claim_status)
  VALUES (l_order_id, 'Test garment', 'Archive test fixture', 0, 'OPEN');

  laundrytrack_phase5_pkg.archive_old_orders(
    p_months => 1200,
    p_batch_size => 1,
    p_archived_count => l_archived_count
  );
  assert_equal('archive batch parent count', 1, l_archived_count);

  SELECT COUNT(*) INTO l_count FROM order_archive WHERE original_order_id = l_order_id;
  assert_equal('archived parent row', 1, l_count);
  SELECT COUNT(*) INTO l_count FROM order_archive_items WHERE order_id = l_order_id;
  assert_equal('archived item row', 1, l_count);
  SELECT COUNT(*) INTO l_count FROM order_archive_payments WHERE order_id = l_order_id;
  assert_equal('archived payment row', 1, l_count);
  SELECT COUNT(*) INTO l_count FROM order_archive_collections WHERE order_id = l_order_id;
  assert_equal('archived collection row', 1, l_count);
  SELECT COUNT(*) INTO l_count FROM order_archive_status_history WHERE order_id = l_order_id;
  assert_equal('archived status-history row', 1, l_count);
  SELECT COUNT(*) INTO l_count FROM order_archive_damage_claims WHERE order_id = l_order_id;
  assert_equal('archived damage-claim row', 1, l_count);
  assert_equal('FN_ORDER_TOTAL includes archived items', 1, fn_order_total(l_order_id));
  assert_equal('FN_PAID_TOTAL includes archived payments', 1, fn_paid_total(l_order_id));
  assert_equal('FN_BALANCE_DUE includes archived history', 0, fn_balance_due(l_order_id));
  assert_equal(
    'FN_CUSTOMER_LIFETIME_VALUE includes archived payments',
    1,
    fn_customer_lifetime_value(l_customer_id)
  );
  SELECT COUNT(*) INTO l_count FROM orders WHERE order_id = l_order_id;
  assert_equal('live source order removed after copying', 0, l_count);

  INSERT INTO orders (customer_id, order_date, order_status, customer_type)
  VALUES (l_customer_id, ADD_MONTHS(SYSTIMESTAMP, -1201), 'CANCELLED', 'UNKNOWN')
  RETURNING order_id INTO l_order_id;
  INSERT INTO order_items (order_id, service_id, quantity, unit_price_snapshot)
  VALUES (l_order_id, l_service_id, 1, 1)
  RETURNING order_item_id INTO l_item_id;

  INSERT INTO order_archive
    (original_order_id, customer_id, order_date, order_status, customer_type)
  VALUES (-912345678, l_customer_id, SYSTIMESTAMP, 'CANCELLED', 'UNKNOWN');
  INSERT INTO order_archive_items
    (order_item_id, order_id, service_id, quantity, unit_price_snapshot)
  VALUES (l_item_id, -912345678, l_service_id, 1, 1);

  BEGIN
    laundrytrack_phase5_pkg.archive_old_orders(
      p_months => 1200,
      p_batch_size => 1,
      p_archived_count => l_archived_count
    );
    RAISE_APPLICATION_ERROR(-20231, 'Archive batch did not reject duplicate archived item.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20152 THEN
        SELECT COUNT(*) INTO l_count FROM orders WHERE order_id = l_order_id;
        assert_equal('failed batch preserves source order', 1, l_count);
        SELECT COUNT(*) INTO l_count FROM order_archive
         WHERE original_order_id = l_order_id;
        assert_equal('failed batch rolls back archive parent', 0, l_count);
        DBMS_OUTPUT.PUT_LINE('PASS archive batch duplicate handling: ' || SQLERRM);
      ELSE
        RAISE;
      END IF;
  END;

  BEGIN
    laundrytrack_phase5_pkg.archive_old_orders(
      p_months => 0,
      p_batch_size => 1,
      p_archived_count => l_archived_count
    );
    RAISE_APPLICATION_ERROR(-20232, 'Archive accepted a zero-month retention period.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20150 THEN
        DBMS_OUTPUT.PUT_LINE('PASS archive rejects invalid retention: ' || SQLERRM);
      ELSE
        RAISE;
      END IF;
  END;

  ROLLBACK TO p5_archive_tests_start;
  DBMS_OUTPUT.PUT_LINE('PASS archive test fixtures rolled back to the test savepoint');
END;
/
