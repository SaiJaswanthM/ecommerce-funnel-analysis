-- Leak 1: conversion by session depth (number of product views in the session)
-- purchase_rate counts any purchase, with or without a cart event
WITH b AS (
  SELECT CASE WHEN views<=1 THEN 1 WHEN views=2 THEN 2 WHEN views<=4 THEN 3
              WHEN views<=9 THEN 4 ELSE 5 END AS sort_order,
         CASE WHEN views<=1 THEN '0-1 views' WHEN views=2 THEN '2 views' WHEN views<=4 THEN '3-4 views'
              WHEN views<=9 THEN '5-9 views' ELSE '10+ views' END AS depth,
         has_cart, has_purchase
  FROM session_stages)
SELECT sort_order, depth,
       COUNT(*)                                                    AS sessions,
       ROUND(1.0*COUNT(*)/(SELECT COUNT(*) FROM session_stages),4) AS share_of_sessions,
       ROUND(AVG(has_cart),4)                                      AS cart_rate,
       ROUND(AVG(has_purchase),4)                                  AS purchase_rate
FROM b GROUP BY sort_order, depth ORDER BY sort_order;
