# LaundryTrack physical ERD

The final Oracle-table ERD and its Mermaid source are maintained in
`docs/design/erd.png` and `docs/design/erd_source.mmd`. The Phase IV migration
preserves the application's existing names, including `CUSTOMERS`, `ORDERS`,
`ORDER_ITEMS`, `PAYMENTS`, `COLLECTIONS`, `ORDER_STATUS_HISTORY`, and
`DAMAGE_CLAIMS`; it adds `BRANCHES`, source columns, staging, and archive
snapshots.

The diagram labels PK, FK, UQ, and CK columns and shows crow's-foot
cardinality/optionality and the Oracle delete rule for each FK. Full column
types, justifications, constraints, and relationship decisions are in
`docs/design/data_dictionary.md`.
