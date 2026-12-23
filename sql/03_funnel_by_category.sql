-- Leak 2: cart -> purchase by category (computers split into subcategories)
-- Counts each product once per session. purchases = carted and bought in the same session;
-- lost_carts = carted and not bought in that session
WITH c AS (
  SELECT CASE
           WHEN category_code LIKE 'computers.%'
             THEN substr(category_code,1,instr(substr(category_code,11)||'.','.')+9)
           ELSE substr(category_code,1,instr(category_code||'.', '.')-1)
         END AS category,
         viewed, carted, purchased
  FROM item_stages)
SELECT category,
       SUM(viewed)                 AS views,
       SUM(carted)                 AS carts,
       SUM(carted AND purchased)   AS purchases,
       ROUND(1.0*SUM(viewed AND carted)/NULLIF(SUM(viewed),0),4)    AS view_to_cart,
       ROUND(1.0*SUM(carted AND purchased)/NULLIF(SUM(carted),0),4) AS cart_to_purchase,
       SUM(carted AND NOT purchased)                                AS lost_carts
FROM c GROUP BY category
HAVING SUM(viewed) >= 1000
ORDER BY lost_carts DESC;
