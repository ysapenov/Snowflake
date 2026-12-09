-- 08 · Data quality with Data Metric Functions (DMFs): checks that run inside Snowflake
-- on a schedule and land results in a system table. Requires Enterprise edition.

USE ROLE accountadmin;
GRANT DATABASE ROLE snowflake.data_metric_user TO ROLE retail_engineer;
GRANT EXECUTE DATA METRIC FUNCTION ON ACCOUNT TO ROLE retail_engineer;
GRANT APPLICATION ROLE snowflake.data_quality_monitoring_viewer TO ROLE retail_engineer;

USE ROLE retail_engineer;
USE WAREHOUSE transform_wh;

-- Custom DMF: orders whose order_date is in the future.
CREATE OR REPLACE DATA METRIC FUNCTION retail.ops.future_dated_rows(t TABLE(d DATE))
RETURNS NUMBER
AS
'SELECT COUNT(*) FROM t WHERE d > CURRENT_DATE()';

-- Schedule: re-evaluate whenever the table changes.
ALTER TABLE retail.raw.raw_orders SET DATA_METRIC_SCHEDULE = 'TRIGGER_ON_CHANGES';
ALTER TABLE retail.raw.raw_order_items SET DATA_METRIC_SCHEDULE = 'TRIGGER_ON_CHANGES';

-- System DMFs
ALTER TABLE retail.raw.raw_orders ADD DATA METRIC FUNCTION snowflake.core.null_count ON (customer_id);
ALTER TABLE retail.raw.raw_orders ADD DATA METRIC FUNCTION snowflake.core.duplicate_count ON (order_id);
ALTER TABLE retail.raw.raw_order_items ADD DATA METRIC FUNCTION snowflake.core.duplicate_count ON (order_item_id);
ALTER TABLE retail.raw.raw_order_items ADD DATA METRIC FUNCTION snowflake.core.null_count ON (product_id);
-- Custom DMF
ALTER TABLE retail.raw.raw_orders ADD DATA METRIC FUNCTION retail.ops.future_dated_rows ON (order_date);

-- Results (appear a few minutes after the next change to each table).
SELECT measurement_time, table_name, metric_name, argument_names, value
FROM snowflake.local.data_quality_monitoring_results
WHERE table_database = 'RETAIL'
ORDER BY measurement_time DESC;

-- Ad-hoc evaluation without waiting for the schedule:
SELECT snowflake.core.duplicate_count(SELECT order_id FROM retail.raw.raw_orders) AS duplicate_orders;
