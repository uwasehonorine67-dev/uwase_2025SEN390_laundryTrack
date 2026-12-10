
-- Show holidays in the next calendar month, including year rollover.
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb_name FROM dual;

SELECT holiday_date,
       holiday_name,
       phase6_policy_pkg.fn_is_upcoming_month_holiday(holiday_date)
         AS upcoming_month
  FROM holidays
 WHERE holiday_date >= TRUNC(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1), 'MM')
   AND holiday_date < ADD_MONTHS(
         TRUNC(ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1), 'MM'),
         1
       )
 ORDER BY holiday_date;
