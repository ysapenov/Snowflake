# Snowflake: retail warehouse and cost toolkit

[![SQL parse](https://github.com/ysapenov/Snowflake/actions/workflows/sql-parse.yml/badge.svg)](https://github.com/ysapenov/Snowflake/actions/workflows/sql-parse.yml)
![SnowPro Core](https://img.shields.io/badge/SnowPro-Core_Certified_(2023)-29B5E8?logo=snowflake&logoColor=white)
![Snowpark](https://img.shields.io/badge/Snowpark-Python-29B5E8?logo=snowflake&logoColor=white)

This repo holds three parts. Together they cover how I build and run Snowflake: platform setup, pipelines, governance and keeping the bill under control.

| Part | What's inside |
|---|---|
| [**retail_warehouse/**](retail_warehouse/) | An end-to-end warehouse on the same retail data as my [dbt](https://github.com/ysapenov/dbt) and [SQL](https://github.com/ysapenov/SQL) repos. It covers RBAC, per-workload warehouses, resource monitors, staged loading, Snowpipe, Streams and Tasks, SCD2, Dynamic Tables, Snowpark Python, Data Metric Functions, masking and row access |
| [**cost_toolkit/**](cost_toolkit/) | `ACCOUNT_USAGE` queries I use to find where credits go and how to cut them: cost per warehouse, user and query pattern, right-sizing signals, spilling, pruning, storage and pipeline health |
| [**labs/snowpro-hands-on-lab/**](labs/snowpro-hands-on-lab/) | My SnowPro Core prep lab: TPC-H on Azure, 3NF → star schema, Snowpipe, and performance experiments |

## Retail warehouse

```mermaid
flowchart LR
    F[CSV extracts] -->|PUT + COPY INTO<br/>validation, file lineage| RAW
    B[(Azure Blob)] -. Snowpipe<br/>auto-ingest .-> RAW
    subgraph RETAIL database
        RAW[RAW<br/>tables + stream] -->|views, dedup| STG[STAGING]
        RAW -->|Stream → Task → SQL proc| SCD[dim_product_history<br/>SCD Type 2]
        STG --> FCT[fct_sales<br/>Dynamic Table]
        SCD --> FCT
        FCT --> DAY[fct_sales_daily<br/>Dynamic Table, 15 min lag]
        FCT -->|child task<br/>Snowpark Python| SEG[customer_segments<br/>RFM]
    end
    DAY --> PBI[Power BI<br/>bi_wh, retail_analyst]
    SEG --> PBI
```

Run the scripts in order in a Snowflake worksheet. A free trial works, but pick **Enterprise edition** for steps 08 and 09.

| # | Script | Snowflake features |
|---|---|---|
| 01 | [setup/01_rbac_and_warehouses.sql](retail_warehouse/setup/01_rbac_and_warehouses.sql) | Functional roles (loader, engineer, analyst), **one warehouse per workload**, **resource monitor** with notify and suspend, statement timeout, future grants |
| 02 | [ingest/02_stage_and_copy.sql](retail_warehouse/ingest/02_stage_and_copy.sql) | File format, internal stage, `VALIDATION_MODE` dry run, `COPY INTO` with `METADATA$FILENAME` lineage, `COPY_HISTORY` |
| 03 | [ingest/03_snowpipe_template.sql](retail_warehouse/ingest/03_snowpipe_template.sql) | Storage and notification integrations, external stage, **Snowpipe** auto-ingest |
| 04 | [transform/04_staging_views.sql](retail_warehouse/transform/04_staging_views.sql) | Typed views, dedup of re-sent files with `QUALIFY` |
| 05 | [transform/05_scd2_stream_task.sql](retail_warehouse/transform/05_scd2_stream_task.sql) | **Stream** → **Snowflake Scripting procedure** (transactional SCD2) → **Task** that runs only when the stream has data |
| 06 | [transform/06_dynamic_tables.sql](retail_warehouse/transform/06_dynamic_tables.sql) | **Dynamic Tables** with `TARGET_LAG` and `DOWNSTREAM`, point-in-time cost join, refresh monitoring |
| 07 | [snowpark/07_customer_segments.sql](retail_warehouse/snowpark/07_customer_segments.sql) | **Snowpark Python** procedure (RFM with window functions) as a **child task** in a task graph |
| 08 | [quality/08_data_metric_functions.sql](retail_warehouse/quality/08_data_metric_functions.sql) | System and custom **Data Metric Functions**, `TRIGGER_ON_CHANGES` schedule |
| 09 | [governance/09_masking_row_access_tags.sql](retail_warehouse/governance/09_masking_row_access_tags.sql) | **Tag-based masking** of PII, **row access policy** driven by a mapping table |
| | [teardown.sql](retail_warehouse/teardown.sql) | Removes everything |

**Design choices**
- **Separate warehouses for load, transform and BI.** Each workload's cost shows up separately, and Power BI never queues behind a load. BI gets a longer `AUTO_SUSPEND` to keep the cache warm.
- **Dynamic Tables for marts, Streams and Tasks for SCD2.** Declarative refresh suits aggregates. History tracking needs explicit close-and-open logic in one transaction.
- **Point-in-time costing.** `fct_sales` joins each line to the product version valid on its order date, so margin history doesn't change when prices do.
- **Policies on tags, not columns.** A new column tagged `pii` is masked automatically.

The data is the same synthetic set as the dbt and SQL repos, in [`data/`](data/): 6 stores, 40 products, 8,505 orders and 16,948 order lines.

> CI checks that every script parses as Snowflake SQL. It can't execute them without a Snowflake account. The Data Metric Function file is excluded from that check, because the parser doesn't support DMF syntax yet.

## Cost toolkit

| Query | Answers |
|---|---|
| [01_credits_by_warehouse](cost_toolkit/01_credits_by_warehouse.sql) | What does each warehouse cost per day, compute plus cloud services? |
| [02_cost_per_query_and_user](cost_toolkit/02_cost_per_query_and_user.sql) | Which users and recurring query patterns spend the credits (`QUERY_ATTRIBUTION_HISTORY`)? |
| [03_warehouse_right_sizing](cost_toolkit/03_warehouse_right_sizing.sql) | Should a warehouse scale up (remote spilling), scale out (queueing) or scale down (idle)? |
| [04_expensive_and_failing_queries](cost_toolkit/04_expensive_and_failing_queries.sql) | Which queries are worth tuning: slow, poorly pruned, spilling or failing? |
| [05_storage_and_unused_tables](cost_toolkit/05_storage_and_unused_tables.sql) | Where does storage go (active, Time Travel, Fail-safe), and which big tables has nobody read in 90 days? |
| [06_pipeline_health](cost_toolkit/06_pipeline_health.sql) | Task failures, Snowpipe errors, Dynamic Tables missing their lag, resource monitor headroom |

These pair with my [Snowflake Performance Power BI template](https://github.com/ysapenov/PowerBI/tree/main/templates/snowflake%20performance), which visualizes queueing and spilling from the same views.
