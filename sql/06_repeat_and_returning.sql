-- Leak 3 support: repeat buyers, and first vs returning session conversion
-- Repeat buyer = user with purchases in two or more sessions
-- First session = the user's earliest session in the data; every later one is a returning session
-- Conversion counts any purchase, with or without a cart event
WITH s AS (
  SELECT session_key, user_id,
         MIN(event_time)            AS started,
         MAX(event_type='purchase') AS bought
  FROM events WHERE session_key IS NOT NULL
  GROUP BY session_key, user_id),
r AS (
  SELECT user_id, bought,
         ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY started, session_key) AS session_no
  FROM s),
b AS (SELECT user_id, SUM(bought) AS buying_sessions FROM s GROUP BY user_id HAVING SUM(bought) > 0)
SELECT 1 AS sort_order, 'Repeat-purchase rate' AS metric, 'buyers' AS base,
       COUNT(*) AS base_count, SUM(buying_sessions >= 2) AS converted,
       ROUND(1.0*SUM(buying_sessions >= 2)/COUNT(*),4) AS rate FROM b
UNION ALL
SELECT 2, 'First-session conversion', 'sessions', COUNT(*), SUM(bought), ROUND(AVG(bought),4)
FROM r WHERE session_no = 1
UNION ALL
SELECT 3, 'Returning-session conversion', 'sessions', COUNT(*), SUM(bought), ROUND(AVG(bought),4)
FROM r WHERE session_no > 1
ORDER BY sort_order;
