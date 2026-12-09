-- 05 · Product price history (SCD Type 2) with a Stream, a stored procedure and a Task.
-- Run before 06: fct_sales joins to dim_product_history to cost each line at the price of its day.

USE ROLE retail_engineer;
USE WAREHOUSE transform_wh;
USE SCHEMA retail.marts;

CREATE OR REPLACE TABLE dim_product_history (
    product_sk   NUMBER AUTOINCREMENT,
    product_id   INTEGER,
    product_name VARCHAR,
    category     VARCHAR,
    option_id    VARCHAR,
    list_price   NUMBER(12, 2),
    unit_cost    NUMBER(12, 2),
    valid_from   TIMESTAMP_LTZ,
    valid_to     TIMESTAMP_LTZ,
    is_current   BOOLEAN
);

-- Initial load: every product valid from the start of history.
INSERT INTO dim_product_history (product_id, product_name, category, option_id, list_price, unit_cost,
                                 valid_from, valid_to, is_current)
SELECT product_id, product_name, category, option_id, list_price, unit_cost,
       '2000-01-01'::TIMESTAMP_LTZ, NULL, TRUE
FROM retail.raw.raw_products;

-- The stream records every change to RAW products from this point on.
CREATE OR REPLACE STREAM retail.raw.raw_products_stream ON TABLE retail.raw.raw_products;

CREATE OR REPLACE PROCEDURE retail.ops.apply_product_scd2()
RETURNS VARCHAR
LANGUAGE SQL
AS
$$
DECLARE
    closed INTEGER DEFAULT 0;
    opened INTEGER DEFAULT 0;
BEGIN
    BEGIN TRANSACTION;

    -- Read the stream once; reading it inside a committed DML advances its offset.
    CREATE OR REPLACE TEMPORARY TABLE changes AS
    SELECT product_id, product_name, category, option_id, list_price, unit_cost
    FROM retail.raw.raw_products_stream
    WHERE METADATA$ACTION = 'INSERT';

    -- 1. Close the current version of products whose attributes changed.
    UPDATE retail.marts.dim_product_history AS d
    SET valid_to = CURRENT_TIMESTAMP(), is_current = FALSE
    FROM changes AS c
    WHERE d.product_id = c.product_id
      AND d.is_current
      AND (d.list_price <> c.list_price OR d.unit_cost <> c.unit_cost
           OR d.product_name <> c.product_name OR d.category <> c.category);
    closed := SQLROWCOUNT;

    -- 2. Open a new version for changed and brand-new products.
    INSERT INTO retail.marts.dim_product_history
        (product_id, product_name, category, option_id, list_price, unit_cost, valid_from, valid_to, is_current)
    SELECT c.product_id, c.product_name, c.category, c.option_id, c.list_price, c.unit_cost,
           CURRENT_TIMESTAMP(), NULL, TRUE
    FROM changes AS c
    LEFT JOIN retail.marts.dim_product_history AS d
        ON c.product_id = d.product_id AND d.is_current
    WHERE d.product_id IS NULL;
    opened := SQLROWCOUNT;

    COMMIT;
    RETURN 'closed ' || closed || ', opened ' || opened;
END;
$$;

-- Runs every 5 minutes, but only spends credits when the stream has data.
CREATE OR REPLACE TASK retail.ops.product_scd2_task
    WAREHOUSE = transform_wh
    SCHEDULE = '5 MINUTE'
    WHEN SYSTEM$STREAM_HAS_DATA('retail.raw.raw_products_stream')
AS
    CALL retail.ops.apply_product_scd2();

ALTER TASK retail.ops.product_scd2_task RESUME;

-- Try it: a price change on one product, then run the task now instead of waiting.
UPDATE retail.raw.raw_products SET list_price = list_price * 1.10 WHERE product_id = 101;
EXECUTE TASK retail.ops.product_scd2_task;
-- After a few seconds:
SELECT product_id, list_price, valid_from, valid_to, is_current
FROM dim_product_history WHERE product_id = 101 ORDER BY valid_from;
