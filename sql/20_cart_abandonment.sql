-- 20_cart_abandonment.sql
-- Abandoned carts, their value, and how many were bought later anyway
-- Engine: DuckDB 1.4.4

WITH abandoned AS (
    SELECT session_id FROM sessions WHERE n_carts > 0 AND n_purchases = 0
),
cart_items AS (                -- each product left in an abandoned session
    SELECT e.user_id, e.session_id, e.product_id, MAX(e.price) AS price, MIN(e.event_ts) AS cart_ts
    FROM events e JOIN abandoned a USING (session_id)
    WHERE e.event_type = 'cart' AND e.price > 0
    GROUP BY 1, 2, 3
),
bought AS (
    SELECT user_id, product_id, MAX(event_ts) AS last_purchase_ts
    FROM events WHERE event_type = 'purchase' GROUP BY 1, 2
)
SELECT
    COUNT(DISTINCT c.session_id)                                                    AS abandoned_sessions,
    COUNT(*)                                                                        AS abandoned_items,
    SUM(c.price)                                                                    AS abandoned_value,
    AVG(CASE WHEN b.last_purchase_ts > c.cart_ts THEN 1.0 ELSE 0 END)               AS share_items_bought_later,
    SUM(CASE WHEN b.last_purchase_ts > c.cart_ts THEN c.price ELSE 0 END)           AS value_bought_later
FROM cart_items c
LEFT JOIN bought b USING (user_id, product_id);
