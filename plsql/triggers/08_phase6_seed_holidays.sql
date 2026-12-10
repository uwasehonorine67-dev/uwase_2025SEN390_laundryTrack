-- Student: Uwase Honorine
-- Student ID: 20252SEN390 | Group: B | Project: LaundryTrack
-- Phase VI: seed the known upcoming New Year's Day public holiday.
WHENEVER SQLERROR EXIT SQL.SQLCODE

DECLARE
  l_holiday_count PLS_INTEGER;
BEGIN
  SELECT COUNT(*)
    INTO l_holiday_count
    FROM holidays
   WHERE holiday_date = DATE '2027-01-01';

  IF l_holiday_count = 0 THEN
    INSERT INTO holidays (holiday_date, holiday_name)
    VALUES (DATE '2027-01-01', 'New Year''s Day');
  END IF;
END;
/
