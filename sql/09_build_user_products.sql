-- 09_build_user_products.sql
-- One row per user x product journey (viewed? carted? purchased?)
-- Engine: DuckDB 1.4.4

CREATE OR REPLACE TABLE user_products AS
SELECT
    user_id,
    product_id,
    ANY_VALUE(category_l1)                                              AS category_l1,
    ANY_VALUE(COALESCE(brand, 'unknown'))                               AS brand,
    arg_max(price, event_ts)                                            AS price,
    MAX(CASE WHEN event_type = 'view'     THEN 1 ELSE 0 END)            AS viewed,
    MAX(CASE WHEN event_type = 'cart'     THEN 1 ELSE 0 END)            AS carted,
    MAX(CASE WHEN event_type = 'purchase' THEN 1 ELSE 0 END)            AS purchased,
    COALESCE(SUM(price) FILTER (WHERE event_type = 'purchase' AND price > 0), 0) AS revenue
FROM events
GROUP BY user_id, product_id;
