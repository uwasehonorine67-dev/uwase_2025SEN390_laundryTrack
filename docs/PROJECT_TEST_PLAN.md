# LaundryTrack test plan

## Environment validation
- Oracle Database 21c PDB service is reachable using configured credentials.
- Node.js/npm installed; install backend and frontend dependencies.
- Keep secrets in `backend/.env`; never commit it.

## API smoke tests
1. `GET /api/health` reports the expected PDB and connected user.
2. `GET /api/services` returns seeded services.
3. Create a customer, then an order with one or more items.
4. Verify order total equals item quantity × captured price.
5. Record a partial payment; balance should remain positive.
6. Attempt collection before READY: expect failure.
7. Set status READY and attempt collection with outstanding balance: expect failure.
8. Pay remaining balance; collect: expect success.
9. Collect same order again: expect failure due unique collection and status check.
10. Test status history, damage claim create/list, daily income report.

## Testing status

The Phase V and Phase VI SQL runners have recorded passing results against the
project PDB. The Phase VII API health and weekday-denial/audit paths were also
verified with `LT_API_USER`. The full API/browser checklist above has not all
been exercised; in particular, run the successful order/payment workflow on a
non-holiday weekend. Report the date, PDB, account, and exact tests actually
run. No test screenshots are pre-fabricated.
