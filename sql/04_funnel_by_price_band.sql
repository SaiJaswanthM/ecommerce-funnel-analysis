-- Leak 2 support: cart -> purchase by item price band
-- Counts each product once per session; purchases = carted and bought in the same session
WITH p AS (
  SELECT CASE WHEN price<20 THEN 1 WHEN price<50 THEN 2 WHEN price<100 THEN 3
              WHEN price<250 THEN 4 WHEN price<500 THEN 5 ELSE 6 END AS sort_order,
         CASE WHEN price<20 THEN '<20' WHEN price<50 THEN '20-50' WHEN price<100 THEN '50-100'
              WHEN price<250 THEN '100-250' WHEN price<500 THEN '250-500' ELSE '500+' END AS price_band,
         viewed, carted, purchased
  FROM item_stages)
SELECT sort_order, price_band,
       SUM(viewed)               AS views,
       SUM(carted)               AS carts,
       SUM(carted AND purchased) AS purchases,
       ROUND(1.0*SUM(viewed AND carted)/SUM(viewed),4)    AS view_to_cart,
       ROUND(1.0*SUM(carted AND purchased)/SUM(carted),4) AS cart_to_purchase
FROM p GROUP BY sort_order, price_band ORDER BY sort_order;
