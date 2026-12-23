-- 07_funnel_sessions.sql
-- Session-level view -> cart -> purchase funnel
-- Engine: DuckDB 1.4.4

SELECT
    COUNT(*)                                                                    AS sessions,
    COUNT(*) FILTER (WHERE n_views > 0)                                         AS s_view,
    COUNT(*) FILTER (WHERE n_views > 0 AND n_carts > 0)                         AS s_view_cart,
    COUNT(*) FILTER (WHERE n_views > 0 AND n_carts > 0 AND n_purchases > 0)     AS s_view_cart_purchase,
    COUNT(*) FILTER (WHERE n_purchases > 0)                                     AS s_purchase_any,
    COUNT(*) FILTER (WHERE n_purchases > 0 AND n_carts = 0)                     AS s_purchase_without_cart,
    COUNT(*) FILTER (WHERE n_carts > 0 AND n_purchases = 0)                     AS s_cart_abandoned,
    COUNT(*) FILTER (WHERE first_cart_ts >= first_view_ts
                       AND first_purchase_ts >= first_cart_ts)                  AS s_ordered_view_cart_purchase,
    SUM(revenue)                                                                AS revenue,
    SUM(n_purchases)                                                            AS purchase_events
FROM sessions;
