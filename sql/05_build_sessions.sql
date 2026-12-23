-- 05_build_sessions.sql
-- One row per session
-- Engine: DuckDB 1.4.4

CREATE OR REPLACE TABLE sessions AS
SELECT
    session_id,
    user_id,
    MIN(session_seq)                                               AS session_seq,
    MIN(event_ts)                                                  AS session_start,
    MAX(event_ts)                                                  AS session_end,
    COUNT(*)                                                       AS n_events,
    COUNT(*) FILTER (WHERE event_type = 'view')                    AS n_views,
    COUNT(*) FILTER (WHERE event_type = 'cart')                    AS n_carts,
    COUNT(*) FILTER (WHERE event_type = 'purchase')                AS n_purchases,
    COALESCE(SUM(price) FILTER (WHERE event_type = 'purchase' AND price > 0), 0) AS revenue,
    MIN(event_ts) FILTER (WHERE event_type = 'view')               AS first_view_ts,
    MIN(event_ts) FILTER (WHERE event_type = 'cart')               AS first_cart_ts,
    MIN(event_ts) FILTER (WHERE event_type = 'purchase')           AS first_purchase_ts
FROM events
GROUP BY session_id, user_id;
