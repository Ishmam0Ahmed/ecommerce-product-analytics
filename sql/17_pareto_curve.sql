-- 17_pareto_curve.sql
-- Cumulative revenue share by top x% of entities
-- Engine: DuckDB 1.4.4

SELECT
    entity,
    CAST(CEIL(100.0 * rk / n) AS INTEGER) AS top_pct_of_entities,
    MAX(cum_revenue / total)              AS cum_share_of_revenue
FROM pareto_ranked
GROUP BY 1, 2
ORDER BY 1, 2;
