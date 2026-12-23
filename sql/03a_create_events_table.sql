-- 03a_create_events_table.sql
-- Empty, typed table for the clean events
-- Engine: DuckDB 1.4.4

CREATE OR REPLACE TABLE events (
    event_ts        TIMESTAMP,
    event_type      VARCHAR,
    product_id      BIGINT,
    category_code   VARCHAR,
    brand           VARCHAR,
    price           DOUBLE,
    user_id         BIGINT,
    session_key_raw UBIGINT,
    category_l1     VARCHAR,
    session_seq     INTEGER,
    session_id      BIGINT
);
