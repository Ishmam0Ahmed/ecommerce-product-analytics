-- 04_heavy_users.sql
-- Activity concentration and possible bot traffic
-- Engine: DuckDB 1.4.4

-- How concentrated is activity? Very heavy users are often bots/crawlers and can distort funnels.
WITH per_user AS (
    SELECT user_id, COUNT(*) AS n_events,
           COUNT(*) FILTER (WHERE event_type = 'purchase') AS n_purchases
    FROM events GROUP BY user_id
),
cut AS (SELECT quantile_cont(n_events, 0.999) AS p999 FROM per_user)
SELECT
    MEDIAN(n_events)                                                      AS median_events_per_user,
    ANY_VALUE(c.p999)                                                     AS p999_events_per_user,
    MAX(n_events)                                                         AS max_events_per_user,
    SUM(n_events) FILTER (WHERE n_events > c.p999) * 1.0 / SUM(n_events)  AS share_events_top_0_1pct_users,
    SUM(n_purchases) FILTER (WHERE n_events > c.p999) * 1.0 / NULLIF(SUM(n_purchases), 0) AS share_purchases_top_0_1pct_users
FROM per_user CROSS JOIN cut c;
