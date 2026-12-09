# Snowflake: end-to-end ELT on TPC-H

![SnowPro Core](https://img.shields.io/badge/SnowPro-Core_Certified_(2023)-29B5E8?logo=snowflake&logoColor=white)
![Azure](https://img.shields.io/badge/Azure-Blob_%7C_Event_Grid-0078D4?logo=microsoftazure&logoColor=white)
![Power BI](https://img.shields.io/badge/Power_BI-Snowflake_source-F2C811?logo=powerbi&logoColor=black)

This is the hands-on lab I completed while preparing for the **SnowPro Core certification** (passed in 2023). It builds a complete pipeline on the TPC-H benchmark data, starting from files in Azure Blob Storage and ending in a Power BI dashboard. Each step's SQL is in [`Hands-on Lab/sql/`](Hands-on%20Lab/sql/), and the [full report with screenshots](Hands-on%20Lab/Snowflake%20Hands-on%20Lab%20Report.pdf) is a PDF.

## Architecture

```mermaid
flowchart LR
    A[Azure Blob Storage<br/>TPC-H CSV / DSV] -->|External stage<br/>+ file formats| B[CORE_DWH<br/>3NF, as-is]
    A -. Event Grid → Storage Queue .->|Snowpipe<br/>auto-ingest| B
    B -->|Streams → Procedures → Tasks<br/>every 30 min, only when new data| C[DATA_MART<br/>star schema]
    C --> D[Power BI dashboard]
    C --> E[DBeaver / SnowSQL]
```

## Steps and code

| # | Step | SQL | Snowflake features |
|---|---|---|---|
| 1-2 | Database, stage and file formats | [01_file_formats.sql](Hands-on%20Lab/sql/01_file_formats.sql) | External stage (Azure SAS), CSV and DSV file formats |
| 3a | Load the 3NF core layer | [02_core_dwh_load.sql](Hands-on%20Lab/sql/02_core_dwh_load.sql) | `COPY INTO` with transforms that fix decimal commas and `DD.MM.YY` dates |
| 3b | Build the star-schema mart | [03_data_mart_star_schema.sql](Hands-on%20Lab/sql/03_data_mart_star_schema.sql) | CTAS, denormalized dimensions |
| 3c | Automate incremental loads | [04_streams_procedures_tasks.sql](Hands-on%20Lab/sql/04_streams_procedures_tasks.sql) | **Streams**, **SQL stored procedures**, **Tasks** with `SYSTEM$STREAM_HAS_DATA` |
| 5 | Performance experiments | [05_performance.sql](Hands-on%20Lab/sql/05_performance.sql) | Warehouse sizing, result cache, 3NF vs star schema |
| 6 | Platform features | [06_clone_time_travel_sharing.sql](Hands-on%20Lab/sql/06_clone_time_travel_sharing.sql) | Zero-copy cloning, Time Travel (`UNDROP`), reader-account data sharing |
| 7 | Continuous ingestion | [07_snowpipe_auto_ingest.sql](Hands-on%20Lab/sql/07_snowpipe_auto_ingest.sql) | **Snowpipe** auto-ingest with an Azure notification integration |
| 8 | Partner Connect | (UI) | Fivetran sync from Google Drive; explored Matillion |

## What I measured

- **Warehouse size:** XL ran queries faster than XS, but XS *compiled* faster. Execution time and compilation overhead scale differently.
- **Result cache:** the same query ran about **15× faster** from the result cache. I disabled `USE_CACHED_RESULT` to benchmark fairly.
- **3NF vs star schema:** the TPC-H revenue-by-nation query ran in **1.2 s on the star schema versus 1.6 s on 3NF**, because the mart needs 2 joins where 3NF needs 4.
- **Cloning:** a zero-copy clone of the orders mart finished in under a second.

## In production

I've used Snowflake in two projects, mainly as the warehouse behind Power BI reports. See also:
- [Snowflake Performance Power BI template](https://github.com/ysapenov/PowerBI/tree/main/templates/snowflake%20performance), which monitors queueing and spilled data from `account_usage`
- [dbt](https://github.com/ysapenov/dbt), including the fact-segmentation patterns I used on Snowflake to make large fact tables fit Power BI import mode
- [RetailBench-Agents](https://github.com/ysapenov/retailbench-agents): Snowflake Cortex Agents and semantic views, compared with Microsoft Fabric data agents
