-- 16_pareto_summary.sql
-- Top-1/10/20% revenue share and Gini coefficient
-- Engine: DuckDB 1.4.4

SELECT
    entity,
    ANY_VALUE(n)                                                                     AS n_entities,
    ANY_VALUE(total)                                                                 AS revenue,
    MAX(cum_revenue) FILTER (WHERE rk <= CEIL(0.01 * n)) / ANY_VALUE(total)          AS top1pct_share,
    MAX(cum_revenue) FILTER (WHERE rk <= CEIL(0.10 * n)) / ANY_VALUE(total)          AS top10pct_share,
    MAX(cum_revenue) FILTER (WHERE rk <= CEIL(0.20 * n)) / ANY_VALUE(total)          AS top20pct_share,
    MIN(rk) FILTER (WHERE cum_revenue >= 0.8 * total) * 1.0 / ANY_VALUE(n)           AS share_entities_for_80pct_revenue,
    -- Gini with values sorted ascending: G = 2*sum(i*x_i)/(n*sum x) - (n+1)/n,  i = n - rk + 1
    2.0 * SUM((n - rk + 1) * revenue) / (ANY_VALUE(n) * ANY_VALUE(total))
        - (ANY_VALUE(n) + 1.0) / ANY_VALUE(n)                                        AS gini
FROM pareto_ranked
GROUP BY entity
ORDER BY entity;
