-- Removes everything this project created. Run as ACCOUNTADMIN.
USE ROLE accountadmin;
ALTER TASK IF EXISTS retail.ops.product_scd2_task SUSPEND;
DROP DATABASE IF EXISTS retail;
DROP WAREHOUSE IF EXISTS load_wh;
DROP WAREHOUSE IF EXISTS transform_wh;
DROP WAREHOUSE IF EXISTS bi_wh;
DROP RESOURCE MONITOR IF EXISTS retail_monthly_rm;
DROP ROLE IF EXISTS retail_analyst;
DROP ROLE IF EXISTS retail_engineer;
DROP ROLE IF EXISTS retail_loader;
