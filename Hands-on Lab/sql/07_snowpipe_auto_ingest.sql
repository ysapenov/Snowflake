-- Step 7: Snowpipe auto-ingest from Azure Blob Storage via Event Grid -> Storage Queue.
-- Azure side: Storage Queue, Microsoft.EventGrid provider registered, Event Subscription on blob-created events.

create notification integration SNOWPIPE_DEMO_EVENT
  enabled = true
  type = queue
  notification_provider = azure_storage_queue
  azure_storage_queue_primary_uri = 'https://<storage_account>.queue.core.windows.net/<queue_name>'
  azure_tenant_id = '<azure_tenant_id>';

-- Open the consent URL from this output to grant Snowflake access, then give it the Storage Queue Data Contributor role.
DESC notification integration SNOWPIPE_DEMO_EVENT;

CREATE OR REPLACE pipe EPAM_LAB.PUBLIC.SNOWPIPE_ORDERS
auto_ingest = true
integration = 'SNOWPIPE_DEMO_EVENT'
as
COPY INTO epam_lab.core_dwh.h_orders
FROM (
SELECT t.$1, t.$2, t.$3, replace(t.$4,',','.'),
    TO_DATE(t.$5,'DD.MM.YY'), t.$6, t.$7, t.$8, t.$9
FROM @epam_lab.public.azureblobstage AS t)
file_format = ( format_name= epam_lab.public.DSVFILEFORMAT );

-- Test: upload a 5-line file to the container and check that the row count in h_orders goes up.
