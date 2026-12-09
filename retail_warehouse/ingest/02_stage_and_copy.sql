-- 02 · Ingest: file format, internal stage, PUT, validate, COPY.
-- Upload the four CSVs from ../data with SnowSQL or the Snowflake CLI:
--   snow stage copy data/ @retail.raw.landing --overwrite
--   (or: PUT file://data/*.csv @retail.raw.landing AUTO_COMPRESS=TRUE;)

USE ROLE retail_loader;
USE WAREHOUSE load_wh;
USE SCHEMA retail.raw;

CREATE OR REPLACE FILE FORMAT csv_ff
    TYPE = csv
    SKIP_HEADER = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    NULL_IF = ('', 'NULL')
    EMPTY_FIELD_AS_NULL = TRUE;

CREATE STAGE IF NOT EXISTS landing
    FILE_FORMAT = csv_ff
    COMMENT = 'Landing zone for retail extracts';

CREATE OR REPLACE TABLE raw_stores (
    store_id   INTEGER,
    store_name VARCHAR,
    city       VARCHAR,
    state      VARCHAR,
    channel    VARCHAR,
    opened_on  DATE,
    _loaded_at TIMESTAMP_LTZ DEFAULT CURRENT_TIMESTAMP(),
    _file      VARCHAR
);
CREATE OR REPLACE TABLE raw_products (
    product_id   INTEGER,
    product_name VARCHAR,
    category     VARCHAR,
    option_id    VARCHAR,
    list_price   NUMBER(12, 2),
    unit_cost    NUMBER(12, 2),
    _loaded_at   TIMESTAMP_LTZ DEFAULT CURRENT_TIMESTAMP(),
    _file        VARCHAR
);
CREATE OR REPLACE TABLE raw_orders (
    order_id    INTEGER,
    store_id    INTEGER,
    customer_id VARCHAR,
    order_date  DATE,
    status      VARCHAR,
    _loaded_at  TIMESTAMP_LTZ DEFAULT CURRENT_TIMESTAMP(),
    _file       VARCHAR
);
CREATE OR REPLACE TABLE raw_order_items (
    order_item_id INTEGER,
    order_id      INTEGER,
    product_id    INTEGER,
    quantity      INTEGER,
    unit_price    NUMBER(12, 2),
    _loaded_at    TIMESTAMP_LTZ DEFAULT CURRENT_TIMESTAMP(),
    _file         VARCHAR
);

-- Dry run first: returns parse errors without loading anything.
COPY INTO raw_orders (order_id, store_id, customer_id, order_date, status)
FROM @landing PATTERN = '.*raw_orders[.]csv.*'
VALIDATION_MODE = return_errors;

-- Load. The SELECT form lets us capture lineage (file name) per row.
COPY INTO raw_stores (store_id, store_name, city, state, channel, opened_on, _file)
FROM (SELECT $1, $2, $3, $4, $5, $6, METADATA$FILENAME FROM @landing)
PATTERN = '.*raw_stores[.]csv.*' ON_ERROR = abort_statement;

COPY INTO raw_products (product_id, product_name, category, option_id, list_price, unit_cost, _file)
FROM (SELECT $1, $2, $3, $4, $5, $6, METADATA$FILENAME FROM @landing)
PATTERN = '.*raw_products[.]csv.*' ON_ERROR = abort_statement;

COPY INTO raw_orders (order_id, store_id, customer_id, order_date, status, _file)
FROM (SELECT $1, $2, $3, $4, $5, METADATA$FILENAME FROM @landing)
PATTERN = '.*raw_orders[.]csv.*' ON_ERROR = continue;

COPY INTO raw_order_items (order_item_id, order_id, product_id, quantity, unit_price, _file)
FROM (SELECT $1, $2, $3, $4, $5, METADATA$FILENAME FROM @landing)
PATTERN = '.*raw_order_items[.]csv.*' ON_ERROR = continue;

-- What loaded, what was rejected, per file.
SELECT file_name, status, row_count, row_parsed, first_error_message
FROM TABLE(information_schema.copy_history(
    table_name => 'RAW_ORDERS', start_time => DATEADD(hour, -1, CURRENT_TIMESTAMP())
));

-- Expected: 6 stores, 40 products, 8,505 orders, 16,948 order items.
SELECT 'stores' AS tbl, COUNT(*) AS n FROM raw_stores
UNION ALL SELECT 'products', COUNT(*) FROM raw_products
UNION ALL SELECT 'orders', COUNT(*) FROM raw_orders
UNION ALL SELECT 'order_items', COUNT(*) FROM raw_order_items;
