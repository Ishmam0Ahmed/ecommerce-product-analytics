-- 03b_dedupe_and_sessionise.sql
-- Remove duplicate events, then build 30-minute inactivity sessions with LAG + running SUM
-- Engine: DuckDB 1.4.4
-- Parameters (filled in by the notebook): ${gap_min}, ${n_buckets}, ${bucket}

-- Run once per user bucket (bucket = 0 .. n_buckets-1). Every event of a user lands in the same bucket,
-- so sessions are never split, and the window functions only ever sort 1/n of the 110M rows (flat memory).
INSERT INTO events BY NAME
WITH dedup AS (                -- 1. drop exact duplicate rows and unusable records
    SELECT DISTINCT
        event_ts, event_type, product_id, category_code, brand, price, user_id, session_key_raw
    FROM raw_events
    WHERE event_ts IS NOT NULL AND user_id IS NOT NULL AND product_id IS NOT NULL
      AND event_type IN ('view', 'cart', 'purchase')
      AND hash(user_id) % ${n_buckets} = ${bucket}
),
enriched AS (                  -- 2. derived columns used everywhere downstream
    SELECT
        *,
        COALESCE(NULLIF(split_part(category_code, '.', 1), ''), 'unknown') AS category_l1,
        CASE event_type WHEN 'view' THEN 1 WHEN 'cart' THEN 2 ELSE 3 END AS step_rank
    FROM dedup
),
gaps AS (                      -- 3. time since the user's previous event
    SELECT
        *,
        LAG(event_ts) OVER (PARTITION BY user_id ORDER BY event_ts, step_rank, product_id) AS prev_ts
    FROM enriched
),
flags AS (                     -- 4. a gap longer than the threshold starts a new session
    SELECT
        *,
        CASE WHEN prev_ts IS NULL
               OR date_diff('second', prev_ts, event_ts) > ${gap_min} * 60
             THEN 1 ELSE 0 END AS is_new_session
    FROM gaps
),
numbered AS (                  -- 5. running count of session starts = session number per user
    SELECT
        * EXCLUDE (prev_ts, is_new_session, step_rank),
        CAST(SUM(is_new_session) OVER (
            PARTITION BY user_id ORDER BY event_ts, step_rank, product_id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS INTEGER) AS session_seq
    FROM flags
)
SELECT *, user_id * 10000 + session_seq AS session_id   -- <= ~2,900 sessions/user possible in 61 days
FROM numbered;
