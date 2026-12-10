-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Archive closed orders in bounded batches and roll back the whole call on error.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE PACKAGE BODY laundrytrack_phase5_pkg AS
  TYPE t_order_id_tab IS TABLE OF orders.order_id%TYPE
    INDEX BY PLS_INTEGER;

  CURSOR c_eligible_orders (p_cutoff IN DATE) IS
    SELECT o.order_id
      FROM orders o
     WHERE o.order_date < CAST(p_cutoff AS TIMESTAMP)
       AND o.order_status IN ('COLLECTED', 'CANCELLED')
       AND NOT EXISTS (
             SELECT 1
               FROM order_archive a
              WHERE a.original_order_id = o.order_id
           )
     ORDER BY o.order_date, o.order_id
     FOR UPDATE OF o.order_status;

  FUNCTION p_cutoff_date (
    p_months IN PLS_INTEGER
  ) RETURN DATE
  IS
  BEGIN
    RETURN ADD_MONTHS(TRUNC(SYSDATE), -p_months);
  EXCEPTION
    WHEN VALUE_ERROR THEN
      RAISE_APPLICATION_ERROR(-20151, 'The archive retention period is out of range.');
  END p_cutoff_date;

  PROCEDURE p_archive_batch (
    p_order_ids IN t_order_id_tab
  )
  IS
    e_duplicate_archive EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_duplicate_archive, -1);
  BEGIN
    FORALL i IN INDICES OF p_order_ids
      INSERT INTO order_archive (
        original_order_id, customer_id, order_date, due_date, order_status,
        notes, source_order_code, branch_id, branch_name_snapshot,
        district_snapshot, pickup_date, customer_type, total_expense
      )
      SELECT o.order_id, o.customer_id, o.order_date, o.due_date,
             o.order_status, o.notes, o.source_order_code, o.branch_id,
             b.branch_name, b.district, o.pickup_date, o.customer_type,
             o.total_expense
        FROM orders o
        LEFT JOIN branches b ON b.branch_id = o.branch_id
       WHERE o.order_id = p_order_ids(i);

    FORALL i IN INDICES OF p_order_ids
      INSERT INTO order_archive_items (
        order_item_id, order_id, service_id, quantity, unit_price_snapshot
      )
      SELECT oi.order_item_id, oi.order_id, oi.service_id, oi.quantity,
             oi.unit_price_snapshot
        FROM order_items oi
       WHERE oi.order_id = p_order_ids(i);

    FORALL i IN INDICES OF p_order_ids
      INSERT INTO order_archive_payments (
        payment_id, order_id, payment_date, amount, payment_method, reference
      )
      SELECT p.payment_id, p.order_id, p.payment_date, p.amount,
             p.payment_method, p.reference
        FROM payments p
       WHERE p.order_id = p_order_ids(i);

    FORALL i IN INDICES OF p_order_ids
      INSERT INTO order_archive_collections (
        collection_id, order_id, collected_at, collected_by, collection_notes
      )
      SELECT c.collection_id, c.order_id, c.collected_at, c.collected_by,
             c.collection_notes
        FROM collections c
       WHERE c.order_id = p_order_ids(i);

    FORALL i IN INDICES OF p_order_ids
      INSERT INTO order_archive_status_history (
        history_id, order_id, old_status, new_status, changed_at, remarks
      )
      SELECT h.history_id, h.order_id, h.old_status, h.new_status,
             h.changed_at, h.remarks
        FROM order_status_history h
       WHERE h.order_id = p_order_ids(i);

    FORALL i IN INDICES OF p_order_ids
      INSERT INTO order_archive_damage_claims (
        claim_id, order_id, item_description, claim_details,
        compensation_amount, claim_status, created_at, resolved_at, notes
      )
      SELECT d.claim_id, d.order_id, d.item_description, d.claim_details,
             d.compensation_amount, d.claim_status, d.created_at,
             d.resolved_at, d.notes
        FROM damage_claims d
       WHERE d.order_id = p_order_ids(i);

    FORALL i IN INDICES OF p_order_ids
      DELETE FROM order_items
       WHERE order_id = p_order_ids(i);

    FORALL i IN INDICES OF p_order_ids
      DELETE FROM payments
       WHERE order_id = p_order_ids(i);

    FORALL i IN INDICES OF p_order_ids
      DELETE FROM collections
       WHERE order_id = p_order_ids(i);

    FORALL i IN INDICES OF p_order_ids
      DELETE FROM order_status_history
       WHERE order_id = p_order_ids(i);

    FORALL i IN INDICES OF p_order_ids
      DELETE FROM damage_claims
       WHERE order_id = p_order_ids(i);

    FORALL i IN INDICES OF p_order_ids
      DELETE FROM orders
       WHERE order_id = p_order_ids(i);
  EXCEPTION
    WHEN e_duplicate_archive THEN
      RAISE_APPLICATION_ERROR(-20152, 'An order in this batch was already archived.');
  END p_archive_batch;

  PROCEDURE archive_old_orders (
    p_months IN PLS_INTEGER DEFAULT 12,
    p_batch_size IN PLS_INTEGER DEFAULT 100,
    p_archived_count OUT PLS_INTEGER
  )
  IS
    l_cutoff DATE;
    l_order_ids t_order_id_tab;
  BEGIN
    SAVEPOINT p5_archive_orders_start;
    p_archived_count := 0;

    IF p_months IS NULL OR p_months < 1 THEN
      RAISE_APPLICATION_ERROR(-20150, 'Archive retention must be at least one month.');
    END IF;
    IF p_batch_size IS NULL OR p_batch_size < 1 THEN
      RAISE_APPLICATION_ERROR(-20154, 'Archive batch size must be greater than zero.');
    END IF;

    l_cutoff := p_cutoff_date(p_months);
    OPEN c_eligible_orders(l_cutoff);
    LOOP
      FETCH c_eligible_orders
        BULK COLLECT INTO l_order_ids
        LIMIT p_batch_size;
      EXIT WHEN l_order_ids.COUNT = 0;

      p_archive_batch(l_order_ids);
      p_archived_count := p_archived_count + l_order_ids.COUNT;
    END LOOP;
    CLOSE c_eligible_orders;
  EXCEPTION
    WHEN OTHERS THEN
      IF c_eligible_orders%ISOPEN THEN
        CLOSE c_eligible_orders;
      END IF;
      ROLLBACK TO p5_archive_orders_start;
      p_archived_count := 0;
      IF SQLCODE BETWEEN -20999 AND -20000 THEN
        RAISE;
      END IF;
      RAISE_APPLICATION_ERROR(
        -20153,
        'Archive batch failed and was rolled back: ' || SQLERRM
      );
  END archive_old_orders;
END laundrytrack_phase5_pkg;
/
SHOW ERRORS PACKAGE BODY laundrytrack_phase5_pkg
