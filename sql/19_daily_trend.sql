-- 19_daily_trend.sql
-- Daily traffic and revenue
-- Engine: DuckDB 1.4.4

SELECT
    CAST(event_ts AS DATE)                               AS day,
    COUNT(*) FILTER (WHERE event_type = 'view')          AS views,
    COUNT(*) FILTER (WHERE event_type = 'cart')          AS carts,
    COUNT(*) FILTER (WHERE event_type = 'purchase')      AS purchases,
    COALESCE(SUM(price) FILTER (WHERE event_type = 'purchase' AND price > 0), 0) AS revenue,
    COUNT(DISTINCT user_id)                              AS active_users
FROM events
GROUP BY 1
ORDER BY 1;
