-- 14_rfm_segments.sql
-- Size and value of each RFM segment
-- Engine: DuckDB 1.4.4

SELECT
    segment,
    COUNT(*)              AS customers,
    SUM(monetary)         AS revenue,
    AVG(recency_days)     AS avg_recency_days,
    AVG(frequency)        AS avg_orders,
    AVG(monetary)         AS avg_revenue_per_customer,
    MEDIAN(monetary)      AS median_revenue_per_customer
FROM rfm
GROUP BY segment
ORDER BY revenue DESC;
