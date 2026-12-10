# LaundryTrack database design

The Phase IV physical design extends the existing Oracle schema and preserves
all application table names. It is based on the 550-row synthetic local CSV
documented in `data/dataset_card.md`.

## Phase IV deliverables

- `erd.png` — final ERD; `erd_source.mmd` is the Mermaid source and
- `data_dictionary.md` — Oracle column dictionary, 3NF rationale, constraints,
  delete rules, indexes, views, and verified load/validation results.
- `normalization.md` — source mapping and UNF-to-3NF reasoning.
- `database/ddl/01_create_tables.sql` through `04_views.sql` — additive schema,
  named constraints, indexes, and views.
- `database/ddl/05_archive_upgrade.sql` — keeps new order fields in archive
  snapshots.
- `database/dml/05_staging_load.sql` and `.ctl`, `06_clean.sql`, and
  `07_load_tables.sql` — staging, cleaning, and parent-first loading.
- `database/tests/08_constraint_tests.sql` through `10_validation.sql` and
  `queries/test_queries.sql` — constraint, delete-rule, view, join, and
  validation tests.
- `screenshots/phase4_*.txt` — SQL*Plus transcripts with the PDB name and real
  test output; corresponding PNGs render those transcripts for submission.
  `phase4_staging_load.png` shows the staged-row count with the PDB name;
  `05_staging_load.log` is the SQL*Loader evidence.

Run one-time DDL in numeric order after the Phase III schema and tablespaces
exist. Load the raw CSV only once into the staging table; rerun cleaning and
MERGE scripts as needed. The current project PDB is
`B_20252SEN390_HONORINE_LT_DB`.
