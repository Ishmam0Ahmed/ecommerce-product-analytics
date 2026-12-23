-- 11_funnel_new_vs_returning.sql
-- Funnel for first-visit vs returning-visit sessions
-- Engine: DuckDB 1.4.4

SELECT
    CASE WHEN session_seq = 1 THEN 'first visit' ELSE 'returning visit' END AS visitor_type,
    COUNT(*)                                        AS sessions,
    COUNT(*) FILTER (WHERE n_views > 0)             AS s_view,
    COUNT(*) FILTER (WHERE n_views > 0 AND n_carts > 0) AS s_view_cart,
    COUNT(*) FILTER (WHERE n_purchases > 0)         AS s_purchase,
    SUM(revenue)                                    AS revenue
FROM sessions
GROUP BY 1
ORDER BY 1;
