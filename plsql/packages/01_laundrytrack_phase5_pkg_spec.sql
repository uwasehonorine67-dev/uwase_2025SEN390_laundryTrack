-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Public batch-archive API; row-level helpers remain private to the body.
WHENEVER SQLERROR EXIT SQL.SQLCODE

CREATE OR REPLACE PACKAGE laundrytrack_phase5_pkg AS
  PROCEDURE archive_old_orders (
    p_months IN PLS_INTEGER DEFAULT 12,
    p_batch_size IN PLS_INTEGER DEFAULT 100,
    p_archived_count OUT PLS_INTEGER
  );
END laundrytrack_phase5_pkg;
/
SHOW ERRORS PACKAGE laundrytrack_phase5_pkg
