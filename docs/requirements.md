# LaundryTrack requirements

Based on the proposal and uploaded ERD:
- Register customers and find them by phone.
- Record orders, services, quantities and price snapshots.
- Calculate total, payments and outstanding balance; support partial payments.
- Track status and preserve status history.
- Collection is allowed only when status is READY and balance is zero.
- Prevent duplicate collection.
- Produce daily income and pending/unpaid order reports.

The uploaded ERD does not show all process extensions. The current schema includes
`DAMAGE_CLAIMS` and order-archive tables, and the archive workflow is tested in
Phase V. SMS notification is not implemented; treat it as future work and do not
claim it as a completed feature.
