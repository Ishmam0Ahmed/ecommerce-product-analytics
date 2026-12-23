-- 21_cuped_user_table.sql
-- User-level pre-period covariates and post-period revenue for the CUPED demo
-- Engine: DuckDB 1.4.4
-- Parameters (filled in by the notebook): ${split}

-- One row per user active in the 'experiment' period, with pre-period (October) covariates.
SELECT
    user_id,
    COALESCE(SUM(price) FILTER (WHERE event_type = 'purchase' AND price > 0 AND event_ts <  TIMESTAMP '${split}'), 0) AS pre_revenue,
    COUNT(*)            FILTER (WHERE event_type = 'view'     AND event_ts <  TIMESTAMP '${split}')           AS pre_views,
    COUNT(*)            FILTER (WHERE event_type = 'cart'     AND event_ts <  TIMESTAMP '${split}')           AS pre_carts,
    COUNT(*)            FILTER (WHERE event_type = 'purchase' AND event_ts <  TIMESTAMP '${split}')           AS pre_purchases,
    COALESCE(SUM(price) FILTER (WHERE event_type = 'purchase' AND price > 0 AND event_ts >= TIMESTAMP '${split}'), 0) AS post_revenue
FROM events
GROUP BY user_id
HAVING COUNT(*) FILTER (WHERE event_ts >= TIMESTAMP '${split}') > 0;
