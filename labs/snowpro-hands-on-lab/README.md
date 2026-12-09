# SnowPro hands-on lab: ELT on TPC-H

This is the lab I completed while preparing for the **SnowPro Core certification** (passed in 2023). It runs on Azure Blob Storage, goes through a 3NF core and a star-schema mart, and ends in Power BI. The [full report with screenshots](Snowflake%20Hands-on%20Lab%20Report.pdf) is a PDF.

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
| 1-2 | Database, stage and file formats | [01_file_formats.sql](sql/01_file_formats.sql) | External stage (Azure SAS), CSV and DSV file formats |
| 3a | Load the 3NF core layer | [02_core_dwh_load.sql](sql/02_core_dwh_load.sql) | `COPY INTO` with transforms that fix decimal commas and `DD.MM.YY` dates |
| 3b | Build the star-schema mart | [03_data_mart_star_schema.sql](sql/03_data_mart_star_schema.sql) | CTAS, denormalized dimensions |
| 3c | Automate incremental loads | [04_streams_procedures_tasks.sql](sql/04_streams_procedures_tasks.sql) | **Streams**, **SQL stored procedures**, **Tasks** with `SYSTEM$STREAM_HAS_DATA` |
| 5 | Performance experiments | [05_performance.sql](sql/05_performance.sql) | Warehouse sizing, result cache, 3NF vs star schema |
| 6 | Platform features | [06_clone_time_travel_sharing.sql](sql/06_clone_time_travel_sharing.sql) | Zero-copy cloning, Time Travel (`UNDROP`), reader-account data sharing |
| 7 | Continuous ingestion | [07_snowpipe_auto_ingest.sql](sql/07_snowpipe_auto_ingest.sql) | **Snowpipe** auto-ingest with an Azure notification integration |
| 8 | Partner Connect | (UI) | Fivetran sync from Google Drive; explored Matillion |

## What I measured

- **Warehouse size:** XL ran queries faster than XS, but XS *compiled* faster. Execution time and compilation overhead scale differently.
- **Result cache:** the same query ran about **15× faster** from the result cache. I disabled `USE_CACHED_RESULT` to benchmark fairly.
- **3NF vs star schema:** the TPC-H revenue-by-nation query ran in **1.2 s on the star schema versus 1.6 s on 3NF**, because the mart needs 2 joins where 3NF needs 4.
- **Cloning:** a zero-copy clone of the orders mart finished in under a second.

## Original lab brief

<details>
<summary>Task description</summary>

Lab Overview  
For those who begin to study Snowflake from scratch, it is recommended to start with “Hands-On Lab Guide for Snowflake Free Trial” that describes how to work with the main database features in the form of step-by-step guide.  
This Lab offers a high-level description of the practical task for self-directed learning.  
The target group for the Lab are DWBI engineers with experience in building Data Warehouses using other databases (Oracle, MS SQL, Teradata, etc.).  

Lab Data Set  
Data set from TPC-H benchmark (https://www.tpc.org/tpch/) is proposed for the Lab. TPC-H allows you to generate data for 8 tables. The data volume (in gigabytes) is defined by scale factor (SF). 

Lab Description  
Hands-on-lab is considered as completed if you score >= 60 points.  
(Tasks 1, 8 – 5 points each, Tasks 2, 4, 5, 6 – 10 points each, Task 3 – 30 points, Task 7 – 20 points).

1.	Database creation  
First, you need to create a separate database in Snowflake.

2.	Data loading  
In this step, you need to load Lab data set to internal (Snowflake) or external stage.  If you have an existing account in AWS/GCP/Azure cloud, external stage would be preferable. Please note that you may need some data preparation steps before loading.

3.	ELT Data Workflow  
Create two schemas in the DB you created before:  
•	CORE_DWH  
•	DATA_MART  
Develop the following automated data workflow:  
Stage -> CORE_DWH -> DATA_MART  
Data in CORE_DWH should be modeled according to 3NF (as is - no transformation). Star Schema is a target data model for DATA_MART (data should be transformed accordingly).  
The following Snowflake features should be used:  
•	Tasks  
•	Stored Procedures  
•	Tables Streams

4.	Snowflake & 3rd party tools  
When the data is loaded to DATA_MART schema, connect Snowflake as a data source from any BI tool (Tableau, PowerBI, Qlik Sense, etc.) and create a simple dashboard.
Also, try connecting to Snowflake from any SQL editor (e.g. DBeaver).

5.	Snowflake SQL  
•	Create several warehouses of different sizes and compare their performance;  
•	Test how Snowflake leverages different types of cashes;  
•	Rewrite a couple of queries to execute on Start Schema data model and compare performance (3NF vs Star Schema);  
•	Execute queries using SnowSQL (CLI Client).

6.	Other Snowflake features  
Learn and test other interesting Snowflake features:  
•	Object Cloning;  
•	Time Travel;  
•	Data Sharing - share your DATA_MART schema with a colleague who helps you with this Lab.

7.	Snowpipe  
Automated incremental data loading using Snowpipe. Split lineitem & order files into several parts and simulate their sequential loading to stage buckets.

8.	Additional tasks  
Connect your Snowflake account with partner applications available for a free trial (e.g. Fivetran, Periscope Data, Matillion in Partner Connect menu). Explore how selected tools work.
</details>
