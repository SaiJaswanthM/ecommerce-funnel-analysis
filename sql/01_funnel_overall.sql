-- Session funnel: each stage is a subset of the one before (definitions in 00)
-- Purchase = bought at or after the first cart event. Direct purchases (no cart) are not counted here.
WITH s AS (
  SELECT SUM(is_view) AS v, SUM(is_cart) AS c, SUM(is_cart_purchase) AS p FROM session_stages)
SELECT 1 AS step, 'View' AS stage, v AS sessions, 1.0 AS conv_from_prev, 1.0 AS conv_from_view FROM s
UNION ALL
SELECT 2, 'Cart', c, ROUND(1.0*c/v,4), ROUND(1.0*c/v,4) FROM s
UNION ALL
SELECT 3, 'Purchase', p, ROUND(1.0*p/c,4), ROUND(1.0*p/v,4) FROM s
ORDER BY step;
