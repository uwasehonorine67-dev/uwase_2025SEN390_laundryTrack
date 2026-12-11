# ERD alignment / schema decisions

The uploaded ERD includes CUSTOMER, ORDERS, SERVICES, ORDER_ITEMS, PAYMENTS,
COLLECTIONS, and ORDER_STATUS_HISTORY. The current implementation keeps these
entities and the snapshot price, and extends the design with branches, damage
claims, and order/archive child tables.

The archive workflow is implemented and tested in Phase V. SMS delivery is not
implemented and remains future work; do not claim it as a completed feature.

**Important logic review:** collection is allowed only when status is READY and
outstanding balance is zero. The Phase V procedures enforce both conditions,
and the unique collection order key prevents collecting an order twice. Payment
and collection workflow tests are recorded in the Phase V transcript.
