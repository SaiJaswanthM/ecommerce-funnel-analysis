-- Leak 3: weekly cohort retention (any event), cohorts = week of first event (Monday start)
WITH e AS (
  SELECT user_id, date(event_time, '-' || ((CAST(strftime('%w',event_time) AS INT)+6)%7) || ' days') AS wk
  FROM events),
first AS (SELECT user_id, MIN(wk) AS cohort_week FROM e GROUP BY user_id),
act AS (
  SELECT DISTINCT e.user_id, f.cohort_week,
         CAST((julianday(e.wk)-julianday(f.cohort_week))/7 AS INT) AS weeks_since
  FROM e JOIN first f USING(user_id)),
sz AS (SELECT cohort_week, COUNT(*) AS cohort_size FROM first GROUP BY cohort_week)
SELECT a.cohort_week, s.cohort_size, a.weeks_since,
       COUNT(*) AS active_users,
       ROUND(1.0*COUNT(*)/s.cohort_size,4) AS retention
FROM act a JOIN sz s USING(cohort_week)
WHERE a.weeks_since <= 8
GROUP BY a.cohort_week, s.cohort_size, a.weeks_since
ORDER BY a.cohort_week, a.weeks_since;
