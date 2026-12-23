-- 15_pareto_build.sql
-- Rank products, brands and customers by revenue
-- Engine: DuckDB 1.4.4

CREATE OR REPLACE TABLE pareto_ranked AS
WITH items AS (
    SELECT 'product' AS entity, CAST(product_id AS VARCHAR) AS id, SUM(price) AS revenue
    FROM events WHERE event_type = 'purchase' AND price > 0 GROUP BY product_id
    UNION ALL
    SELECT 'brand', brand, SUM(price)
    FROM events WHERE event_type = 'purchase' AND price > 0 AND brand IS NOT NULL GROUP BY brand
    UNION ALL
    SELECT 'customer', CAST(user_id AS VARCHAR), SUM(price)
    FROM events WHERE event_type = 'purchase' AND price > 0 GROUP BY user_id
)
SELECT
    entity, id, revenue,
    ROW_NUMBER() OVER (PARTITION BY entity ORDER BY revenue DESC, id) AS rk,
    COUNT(*)     OVER (PARTITION BY entity)                           AS n,
    SUM(revenue) OVER (PARTITION BY entity)                           AS total,
    SUM(revenue) OVER (PARTITION BY entity ORDER BY revenue DESC, id
                       ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cum_revenue
FROM items;
