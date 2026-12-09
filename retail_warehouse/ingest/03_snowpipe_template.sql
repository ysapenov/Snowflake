-- 03 · Continuous loading with Snowpipe (template).
-- Needs cloud storage + event notifications. See ../../labs/snowpro-hands-on-lab for the
-- Azure Event Grid walkthrough. Fill in the placeholders, then run as ACCOUNTADMIN.

USE ROLE accountadmin;

CREATE STORAGE INTEGRATION IF NOT EXISTS retail_azure_int
    TYPE = external_stage
    STORAGE_PROVIDER = 'AZURE'
    ENABLED = TRUE
    AZURE_TENANT_ID = '<azure_tenant_id>'
    STORAGE_ALLOWED_LOCATIONS = ('azure://<account>.blob.core.windows.net/<container>/orders/');

CREATE NOTIFICATION INTEGRATION IF NOT EXISTS retail_orders_queue_int
    ENABLED = TRUE
    TYPE = queue
    NOTIFICATION_PROVIDER = azure_storage_queue
    AZURE_STORAGE_QUEUE_PRIMARY_URI = 'https://<account>.queue.core.windows.net/<queue>'
    AZURE_TENANT_ID = '<azure_tenant_id>';

GRANT USAGE ON INTEGRATION retail_azure_int TO ROLE retail_loader;
GRANT USAGE ON INTEGRATION retail_orders_queue_int TO ROLE retail_loader;

USE ROLE retail_loader;
USE SCHEMA retail.raw;

CREATE STAGE IF NOT EXISTS orders_ext
    STORAGE_INTEGRATION = retail_azure_int
    URL = 'azure://<account>.blob.core.windows.net/<container>/orders/'
    FILE_FORMAT = csv_ff;

CREATE PIPE IF NOT EXISTS orders_pipe
    AUTO_INGEST = TRUE
    INTEGRATION = 'RETAIL_ORDERS_QUEUE_INT'
AS
COPY INTO raw_orders (order_id, store_id, customer_id, order_date, status, _file)
FROM (SELECT $1, $2, $3, $4, $5, METADATA$FILENAME FROM @orders_ext);

-- Health check
SELECT SYSTEM$PIPE_STATUS('retail.raw.orders_pipe');
