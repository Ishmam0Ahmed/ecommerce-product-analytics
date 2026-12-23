-- 18_time_patterns.sql
-- Traffic, purchases and session conversion by weekday x hour
-- Engine: DuckDB 1.4.4

WITH ev AS (
    SELECT
        isodow(event_ts) AS dow, hour(event_ts) AS hr,
        COUNT(*) FILTER (WHERE event_type = 'view')      AS views,
        COUNT(*) FILTER (WHERE event_type = 'cart')      AS carts,
        COUNT(*) FILTER (WHERE event_type = 'purchase')  AS purchases,
        COALESCE(SUM(price) FILTER (WHERE event_type = 'purchase' AND price > 0), 0) AS revenue
    FROM events
    GROUP BY 1, 2
),
se AS (
    SELECT
        isodow(session_start) AS dow, hour(session_start) AS hr,
        COUNT(*)                                AS sessions,
        COUNT(*) FILTER (WHERE n_purchases > 0) AS purchase_sessions
    FROM sessions
    GROUP BY 1, 2
)
SELECT ev.*, se.sessions, se.purchase_sessions,
       se.purchase_sessions * 1.0 / se.sessions AS session_conversion
FROM ev JOIN se USING (dow, hr)
ORDER BY dow, hr;
