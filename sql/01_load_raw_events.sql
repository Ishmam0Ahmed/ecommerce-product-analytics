-- 01_load_raw_events.sql
-- Load the Oct + Nov 2019 event CSVs into one typed table
-- Engine: DuckDB 1.4.4
-- Parameters (filled in by the notebook): ${files}, ${sample_pct}

-- Read every column as text, cast explicitly, keep a deterministic user sample.
-- Timestamps look like '2019-10-01 00:00:04 UTC'; the fallback also accepts ISO strings.
-- Malformed CSV lines are not silently dropped: store_rejects keeps them in reject_errors so we can count them.
CREATE OR REPLACE TABLE raw_events AS
SELECT
    COALESCE(
        try_strptime(event_time, '%Y-%m-%d %H:%M:%S UTC'),
        TRY_CAST(replace(event_time, ' UTC', '') AS TIMESTAMP)
    )                                        AS event_ts,
    event_type,
    TRY_CAST(product_id AS BIGINT)           AS product_id,
    NULLIF(category_code, '')                AS category_code,
    NULLIF(brand, '')                        AS brand,
    TRY_CAST(price AS DOUBLE)                AS price,
    TRY_CAST(user_id AS BIGINT)              AS user_id,
    CASE WHEN user_session IS NULL OR user_session = '' THEN NULL
         ELSE hash(user_session) END         AS session_key_raw   -- 64-bit hash of the site's own session id
FROM read_csv(${files}, header = true, all_varchar = true, store_rejects = true)
WHERE hash(user_id) % 100 < ${sample_pct};
