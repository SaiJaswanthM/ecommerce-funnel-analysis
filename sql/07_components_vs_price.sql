-- Leak 2 check: is the price effect really a PC-components effect?
-- Counts each product once per session; purchases = carted and bought in the same session
WITH i AS (
  SELECT CASE WHEN price<50 THEN 1 WHEN price<250 THEN 2 ELSE 3 END AS sort_order,
         CASE WHEN price<50 THEN 'Under 50' WHEN price<250 THEN '50 to 250' ELSE '250 and over' END AS price_band,
         CASE WHEN category_code LIKE 'computers.components%' THEN 'PC components' ELSE 'Everything else' END AS product_group,
         purchased
  FROM item_stages WHERE carted)
SELECT sort_order, price_band, product_group,
       COUNT(*)                 AS carts,
       SUM(purchased)           AS purchases,
       ROUND(AVG(purchased),4)  AS cart_to_purchase
FROM i GROUP BY sort_order, price_band, product_group
ORDER BY sort_order, product_group DESC;
