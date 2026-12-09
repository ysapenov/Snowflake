-- 01 · Account setup: roles, warehouses, cost guardrails, database and schemas.
-- Run as ACCOUNTADMIN once. Everything else runs as the functional roles created here.

USE ROLE accountadmin;

-- Functional roles: least privilege, granted up to SYSADMIN so admins keep visibility.
CREATE ROLE IF NOT EXISTS retail_loader   COMMENT = 'Loads raw files; write access to RAW only';
CREATE ROLE IF NOT EXISTS retail_engineer COMMENT = 'Builds pipelines in STAGING, MARTS, OPS';
CREATE ROLE IF NOT EXISTS retail_analyst  COMMENT = 'Read-only on MARTS, for BI tools';
GRANT ROLE retail_loader TO ROLE retail_engineer;
GRANT ROLE retail_engineer TO ROLE sysadmin;
GRANT ROLE retail_analyst TO ROLE sysadmin;
SET current_user_name = CURRENT_USER();
GRANT ROLE retail_engineer TO USER IDENTIFIER($current_user_name);

-- One warehouse per workload, so cost is attributable and BI never queues behind loads.
CREATE WAREHOUSE IF NOT EXISTS load_wh
    WAREHOUSE_SIZE = xsmall AUTO_SUSPEND = 60 AUTO_RESUME = TRUE INITIALLY_SUSPENDED = TRUE
    COMMENT = 'COPY / Snowpipe';
CREATE WAREHOUSE IF NOT EXISTS transform_wh
    WAREHOUSE_SIZE = small AUTO_SUSPEND = 60 AUTO_RESUME = TRUE INITIALLY_SUSPENDED = TRUE
    COMMENT = 'Tasks, Dynamic Tables, Snowpark';
CREATE WAREHOUSE IF NOT EXISTS bi_wh
    WAREHOUSE_SIZE = xsmall AUTO_SUSPEND = 300 AUTO_RESUME = TRUE INITIALLY_SUSPENDED = TRUE
    COMMENT = 'Power BI; longer suspend keeps the warehouse cache warm for dashboards';

-- Guardrail: notify at 80%, suspend at 100% of a monthly credit quota.
CREATE OR REPLACE RESOURCE MONITOR retail_monthly_rm
    WITH CREDIT_QUOTA = 20 FREQUENCY = monthly START_TIMESTAMP = immediately
    TRIGGERS ON 80 PERCENT DO NOTIFY
             ON 100 PERCENT DO SUSPEND
             ON 110 PERCENT DO SUSPEND_IMMEDIATE;
ALTER WAREHOUSE load_wh      SET RESOURCE_MONITOR = retail_monthly_rm;
ALTER WAREHOUSE transform_wh SET RESOURCE_MONITOR = retail_monthly_rm;
ALTER WAREHOUSE bi_wh        SET RESOURCE_MONITOR = retail_monthly_rm;

-- Stop runaway queries.
ALTER WAREHOUSE bi_wh SET STATEMENT_TIMEOUT_IN_SECONDS = 600;

CREATE DATABASE IF NOT EXISTS retail;
CREATE SCHEMA IF NOT EXISTS retail.raw;
CREATE SCHEMA IF NOT EXISTS retail.staging;
CREATE SCHEMA IF NOT EXISTS retail.marts;
CREATE SCHEMA IF NOT EXISTS retail.ops;
CREATE SCHEMA IF NOT EXISTS retail.governance;

-- Grants
GRANT USAGE ON WAREHOUSE load_wh      TO ROLE retail_loader;
GRANT USAGE ON WAREHOUSE transform_wh TO ROLE retail_engineer;
GRANT USAGE ON WAREHOUSE bi_wh        TO ROLE retail_analyst;
GRANT USAGE ON DATABASE retail TO ROLE retail_loader;
GRANT USAGE ON DATABASE retail TO ROLE retail_analyst;
GRANT ALL ON SCHEMA retail.raw TO ROLE retail_loader;
GRANT ALL ON SCHEMA retail.staging TO ROLE retail_engineer;
GRANT ALL ON SCHEMA retail.marts TO ROLE retail_engineer;
GRANT ALL ON SCHEMA retail.ops TO ROLE retail_engineer;
GRANT EXECUTE TASK ON ACCOUNT TO ROLE retail_engineer;

-- Analysts read marts only, including tables created later.
GRANT USAGE ON SCHEMA retail.marts TO ROLE retail_analyst;
GRANT SELECT ON FUTURE TABLES IN SCHEMA retail.marts TO ROLE retail_analyst;
GRANT SELECT ON FUTURE VIEWS IN SCHEMA retail.marts TO ROLE retail_analyst;
GRANT SELECT ON FUTURE DYNAMIC TABLES IN SCHEMA retail.marts TO ROLE retail_analyst;
