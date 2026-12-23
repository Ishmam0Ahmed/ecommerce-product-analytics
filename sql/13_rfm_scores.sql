-- 13_rfm_scores.sql
-- RFM scores and named segments for every buyer
-- Engine: DuckDB 1.4.4

CREATE OR REPLACE TABLE rfm AS
WITH orders AS (
    SELECT user_id, session_id, MIN(event_ts) AS order_ts, SUM(price) AS order_value, COUNT(*) AS items
    FROM events
    WHERE event_type = 'purchase' AND price > 0
    GROUP BY user_id, session_id
),
ref AS (SELECT CAST(MAX(event_ts) AS DATE) + 1 AS ref_date FROM events),
per_user AS (
    SELECT
        o.user_id,
        date_diff('day', CAST(MAX(o.order_ts) AS DATE), ANY_VALUE(r.ref_date)) AS recency_days,
        COUNT(*)                                                                AS frequency,
        SUM(o.order_value)                                                      AS monetary
    FROM orders o CROSS JOIN ref r
    GROUP BY o.user_id
),
scored AS (
    SELECT
        *,
        NTILE(5) OVER (ORDER BY recency_days DESC, user_id) AS r_score,   -- 5 = bought most recently
        CASE WHEN frequency >= 6 THEN 5 WHEN frequency >= 4 THEN 4
             WHEN frequency = 3  THEN 3 WHEN frequency = 2  THEN 2 ELSE 1 END AS f_score,
        NTILE(5) OVER (ORDER BY monetary, user_id)          AS m_score    -- 5 = spent the most
    FROM per_user
)
SELECT
    *,
    CASE
        WHEN r_score = 5  AND f_score >= 4          THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 4          THEN 'Loyal'
        WHEN r_score >= 4 AND f_score IN (2, 3)     THEN 'Potential loyalists'
        WHEN r_score = 5  AND f_score = 1           THEN 'New customers'
        WHEN r_score = 4  AND f_score = 1           THEN 'Promising'
        WHEN r_score = 3  AND f_score = 3           THEN 'Need attention'
        WHEN r_score = 3  AND f_score <= 2          THEN 'About to sleep'
        WHEN r_score <= 2 AND f_score = 5           THEN 'Cannot lose them'
        WHEN r_score <= 2 AND f_score >= 3          THEN 'At risk'
        ELSE 'Hibernating'
    END AS segment
FROM scored;
