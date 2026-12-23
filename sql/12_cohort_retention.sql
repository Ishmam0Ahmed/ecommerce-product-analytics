-- 12_cohort_retention.sql
-- Weekly visitor and buyer cohort retention
-- Engine: DuckDB 1.4.4

WITH activity AS (                       -- one row per user per active week
    SELECT
        user_id,
        CAST(date_trunc('week', event_ts) AS DATE)                  AS wk,
        MAX(CASE WHEN event_type = 'purchase' THEN 1 ELSE 0 END)    AS bought
    FROM events
    GROUP BY 1, 2
),
first_seen AS (SELECT user_id, MIN(wk) AS cohort_week FROM activity GROUP BY 1),
first_buy  AS (SELECT user_id, MIN(wk) AS cohort_week FROM activity WHERE bought = 1 GROUP BY 1),
visitor_cohorts AS (
    SELECT 'visitors' AS cohort_type, f.cohort_week,
           date_diff('day', f.cohort_week, a.wk) // 7 AS week_n,
           COUNT(*) AS users
    FROM activity a JOIN first_seen f USING (user_id)
    GROUP BY 1, 2, 3
),
buyer_cohorts AS (
    SELECT 'buyers' AS cohort_type, b.cohort_week,
           date_diff('day', b.cohort_week, a.wk) // 7 AS week_n,
           COUNT(*) AS users
    FROM activity a JOIN first_buy b USING (user_id)
    WHERE a.bought = 1
    GROUP BY 1, 2, 3
)
SELECT * FROM visitor_cohorts
UNION ALL
SELECT * FROM buyer_cohorts
ORDER BY cohort_type, cohort_week, week_n;
