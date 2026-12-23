-- 06_session_validation.sql
-- Sanity-check the sessionisation against the site's own session ids
-- Engine: DuckDB 1.4.4

-- Compare our 30-minute sessions with the session ids the site logged.
WITH pairs AS (                -- distinct (our session, site session) pairs
    SELECT DISTINCT session_id, session_key_raw FROM events WHERE session_key_raw IS NOT NULL
),
ours   AS (SELECT session_id,      COUNT(*) AS k FROM pairs GROUP BY session_id),
theirs AS (SELECT session_key_raw, COUNT(*) AS k FROM pairs GROUP BY session_key_raw),
per_user AS (SELECT user_id, COUNT(*) AS n FROM sessions GROUP BY user_id)
SELECT
    (SELECT COUNT(*) FROM sessions)                                        AS our_sessions,
    (SELECT COUNT(*) FROM theirs)                                          AS site_sessions,
    (SELECT AVG(CASE WHEN k = 1 THEN 1.0 ELSE 0 END) FROM ours)            AS share_our_sessions_within_one_site_session,
    (SELECT AVG(CASE WHEN k = 1 THEN 1.0 ELSE 0 END) FROM theirs)          AS share_site_sessions_within_one_of_ours,
    (SELECT COUNT(*) FROM per_user)                                        AS users,
    (SELECT AVG(n) FROM per_user)                                          AS sessions_per_user,
    (SELECT AVG(n_events) FROM sessions)                                   AS events_per_session,
    (SELECT MEDIAN(date_diff('second', session_start, session_end)) FROM sessions) AS median_session_seconds,
    (SELECT AVG(CASE WHEN n_events = 1 THEN 1.0 ELSE 0 END) FROM sessions) AS single_event_session_share;
