-- Student: UWASE Honorine
-- Student ID: 20252SEN390
-- Group: B
-- Project: LaundryTrack
-- Reports to support the proposal.

-- Today's payments/income
SELECT TRUNC(payment_date) payment_day, SUM(amount) total_income
FROM payments WHERE payment_date >= TRUNC(SYSDATE)
GROUP BY TRUNC(payment_date);

-- Ready/unpaid/pending orders with customer and balance
SELECT o.order_id, c.full_name, o.order_status, o.due_date,
       laundrytrack_pkg.order_total(o.order_id) total,
       laundrytrack_pkg.paid_total(o.order_id) paid,
       laundrytrack_pkg.balance_due(o.order_id) balance
FROM orders o JOIN customers c ON c.customer_id=o.customer_id
WHERE o.order_status IN ('RECEIVED','IN_PROGRESS','READY','UNPAID')
ORDER BY o.due_date NULLS LAST, o.order_date;

-- Open and resolved damage claims for operational follow-up
SELECT claim_id, order_id, item_description, claim_details,
       compensation_amount, claim_status, created_at, resolved_at
FROM damage_claims
ORDER BY created_at DESC, claim_id DESC;
