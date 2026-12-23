-- 02_data_quality.sql
-- Row counts, missing values and bad records in the raw load
-- Engine: DuckDB 1.4.4

SELECT
    COUNT(*)                                               AS rows_loaded,
    COUNT(*) FILTER (WHERE event_ts IS NULL)               AS bad_timestamp,
    COUNT(*) FILTER (WHERE user_id IS NULL)                AS missing_user,
    COUNT(*) FILTER (WHERE product_id IS NULL)             AS missing_product,
    COUNT(*) FILTER (WHERE price IS NULL OR price <= 0)    AS nonpositive_price,
    COUNT(*) FILTER (WHERE category_code IS NULL)          AS missing_category_code,
    COUNT(*) FILTER (WHERE brand IS NULL)                  AS missing_brand,
    COUNT(*) FILTER (WHERE session_key_raw IS NULL)        AS missing_session_id,
    COUNT(*) FILTER (WHERE event_type = 'view')            AS views,
    COUNT(*) FILTER (WHERE event_type = 'cart')            AS carts,
    COUNT(*) FILTER (WHERE event_type = 'purchase')        AS purchases,
    COUNT(*) FILTER (WHERE event_type NOT IN ('view', 'cart', 'purchase')) AS other_event_types,
    MIN(event_ts)                                          AS first_event,
    MAX(event_ts)                                          AS last_event,
    COUNT(DISTINCT user_id)                                AS users,
    COUNT(DISTINCT product_id)                             AS products,
    COUNT(DISTINCT brand)                                  AS brands
FROM raw_events;
