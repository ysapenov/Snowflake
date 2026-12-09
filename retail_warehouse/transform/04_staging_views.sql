-- 04 · Staging: typed, cleaned views over RAW. Cheap (no storage) and always current.

USE ROLE retail_engineer;
USE WAREHOUSE transform_wh;
USE SCHEMA retail.staging;

CREATE OR REPLACE VIEW stg_orders AS
SELECT
    order_id,
    store_id,
    customer_id,
    order_date,
    LOWER(TRIM(status)) AS order_status
FROM retail.raw.raw_orders
QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY _loaded_at DESC) = 1;  -- dedup re-sent files

CREATE OR REPLACE VIEW stg_order_items AS
SELECT order_item_id, order_id, product_id, quantity, unit_price
FROM retail.raw.raw_order_items
QUALIFY ROW_NUMBER() OVER (PARTITION BY order_item_id ORDER BY _loaded_at DESC) = 1;

CREATE OR REPLACE VIEW stg_stores AS
SELECT store_id, store_name, city, state, channel, opened_on
FROM retail.raw.raw_stores;
