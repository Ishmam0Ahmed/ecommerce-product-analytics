-- 10_funnel_by_dimension.sql
-- Journey funnel broken down by category, brand or price band
-- Engine: DuckDB 1.4.4
-- Parameters (filled in by the notebook): ${dim}

-- ${dim} is one of: category_l1, brand, price_band
WITH journeys AS (
    SELECT
        *,
        CASE WHEN price < 10   THEN '0-10'    WHEN price < 50   THEN '10-50'
             WHEN price < 100  THEN '50-100'  WHEN price < 250  THEN '100-250'
             WHEN price < 500  THEN '250-500' WHEN price < 1000 THEN '500-1000'
             ELSE '1000+' END AS price_band
    FROM user_products
)
SELECT
    ${dim}                                                              AS segment,
    COUNT(*) FILTER (WHERE viewed = 1)                                  AS views,
    COUNT(*) FILTER (WHERE viewed = 1 AND carted = 1)                   AS carts,
    COUNT(*) FILTER (WHERE viewed = 1 AND carted = 1 AND purchased = 1) AS carts_purchased,
    COUNT(*) FILTER (WHERE viewed = 1 AND purchased = 1)                AS purchases,
    SUM(revenue)                                                        AS revenue
FROM journeys
GROUP BY 1;
