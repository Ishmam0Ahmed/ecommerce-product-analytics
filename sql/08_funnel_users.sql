-- 08_funnel_users.sql
-- User-level funnel over the whole window
-- Engine: DuckDB 1.4.4

WITH per_user AS (
    SELECT user_id, SUM(n_views) AS v, SUM(n_carts) AS c, SUM(n_purchases) AS p
    FROM sessions GROUP BY user_id
)
SELECT
    COUNT(*)                                         AS users,
    COUNT(*) FILTER (WHERE v > 0)                    AS u_view,
    COUNT(*) FILTER (WHERE v > 0 AND c > 0)          AS u_view_cart,
    COUNT(*) FILTER (WHERE v > 0 AND c > 0 AND p > 0) AS u_view_cart_purchase,
    COUNT(*) FILTER (WHERE p > 0)                    AS u_purchase_any
FROM per_user;
