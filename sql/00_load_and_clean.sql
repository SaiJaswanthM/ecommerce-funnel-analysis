-- Run after importing events.csv into a raw table `events_raw` (run_pipeline.py does this)
-- Session = session_key = user_session + user_id, because 214 session ids are shared by several users
DROP TABLE IF EXISTS events;
CREATE TABLE events AS
SELECT DISTINCT
  datetime(replace(event_time,' UTC',''))      AS event_time,
  event_type,
  product_id,
  category_id,
  COALESCE(NULLIF(category_code,''),'unknown')  AS category_code,
  COALESCE(NULLIF(brand,''),'unknown')          AS brand,
  CAST(price AS REAL)                           AS price,
  user_id,
  NULLIF(user_session,'')                       AS user_session,
  NULLIF(user_session,'') || '_' || user_id     AS session_key
FROM events_raw;
CREATE INDEX idx_session ON events(session_key);
CREATE INDEX idx_user ON events(user_id);

-- Stage definitions: one row per session
DROP VIEW IF EXISTS session_stages;
CREATE VIEW session_stages AS
WITH f AS (
  SELECT session_key,
         SUM(event_type='view')                                   AS views,
         MIN(CASE WHEN event_type='view'     THEN event_time END) AS first_view,
         MIN(CASE WHEN event_type='cart'     THEN event_time END) AS first_cart,
         MAX(CASE WHEN event_type='purchase' THEN event_time END) AS last_purchase
  FROM events WHERE session_key IS NOT NULL
  GROUP BY session_key)
SELECT session_key, views,
       first_view IS NOT NULL                             AS is_view,            -- stage 1
       first_view IS NOT NULL AND first_cart IS NOT NULL  AS is_cart,            -- stage 2
       first_view IS NOT NULL AND first_cart IS NOT NULL
         AND COALESCE(last_purchase >= first_cart, 0)     AS is_cart_purchase,   -- stage 3
       first_cart IS NOT NULL                             AS has_cart,
       last_purchase IS NOT NULL                          AS has_purchase,
       last_purchase IS NOT NULL AND first_cart IS NULL   AS is_direct_purchase  -- outside the funnel
FROM f;

-- One row per product per session, for category and price-band conversion
DROP VIEW IF EXISTS item_stages;
CREATE VIEW item_stages AS
SELECT session_key, product_id,
       MIN(category_code)         AS category_code,
       MIN(price)                 AS price,
       MAX(event_type='view')     AS viewed,
       MAX(event_type='cart')     AS carted,
       MAX(event_type='purchase') AS purchased
FROM events WHERE session_key IS NOT NULL
GROUP BY session_key, product_id;

-- Data-quality checks
SELECT 'raw rows' AS check_name, COUNT(*) AS n FROM events_raw
UNION ALL SELECT 'clean rows', COUNT(*) FROM events
UNION ALL SELECT 'bad timestamps', SUM(event_time IS NULL) FROM events
UNION ALL SELECT 'null session', SUM(session_key IS NULL) FROM events
UNION ALL SELECT 'unknown category', SUM(category_code='unknown') FROM events
UNION ALL SELECT 'unknown brand', SUM(brand='unknown') FROM events
UNION ALL SELECT 'price <= 0', SUM(price <= 0) FROM events
UNION ALL SELECT 'direct purchase sessions (no cart)', SUM(is_direct_purchase) FROM session_stages;
