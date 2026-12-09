-- 07 · Snowpark Python: RFM customer segmentation as a stored procedure,
-- scheduled as a child task of the SCD2 task (a small task graph).

USE ROLE retail_engineer;
USE WAREHOUSE transform_wh;
USE SCHEMA retail.ops;

CREATE OR REPLACE PROCEDURE refresh_customer_segments()
RETURNS VARCHAR
LANGUAGE PYTHON
RUNTIME_VERSION = '3.11'
PACKAGES = ('snowflake-snowpark-python')
HANDLER = 'run'
AS
$$
from snowflake.snowpark import Session, Window
from snowflake.snowpark import functions as F


def run(session: Session) -> str:
    sales = session.table("RETAIL.MARTS.FCT_SALES").filter(F.col("ORDER_STATUS") == "completed")
    as_of = sales.select(F.max("ORDER_DATE")).collect()[0][0]

    rfm = sales.group_by("CUSTOMER_ID").agg(
        F.datediff("day", F.max("ORDER_DATE"), F.lit(as_of)).alias("RECENCY_DAYS"),
        F.count_distinct("ORDER_ID").alias("FREQUENCY"),
        F.sum("NET_SALES").alias("MONETARY"),
    )
    rfm = rfm.with_columns(
        ["R", "F", "M"],
        [
            F.ntile(F.lit(5)).over(Window.order_by(F.col("RECENCY_DAYS").desc())),
            F.ntile(F.lit(5)).over(Window.order_by("FREQUENCY")),
            F.ntile(F.lit(5)).over(Window.order_by("MONETARY")),
        ],
    )
    segment = (
        F.when((F.col("R") >= 4) & (F.col("F") >= 4) & (F.col("M") >= 4), F.lit("Champions"))
        .when((F.col("R") >= 3) & (F.col("F") >= 3), F.lit("Loyal"))
        .when((F.col("R") >= 4) & (F.col("F") <= 2), F.lit("New / promising"))
        .when((F.col("R") <= 2) & (F.col("F") >= 3), F.lit("At risk"))
        .when((F.col("R") <= 2) & (F.col("F") <= 2), F.lit("Hibernating"))
        .otherwise(F.lit("Needs attention"))
    )
    out = rfm.with_column("SEGMENT", segment).with_column("AS_OF", F.lit(as_of))
    out.write.save_as_table("RETAIL.MARTS.CUSTOMER_SEGMENTS", mode="overwrite")
    return f"{out.count()} customers segmented as of {as_of}"
$$;

-- Child task: runs after each successful SCD2 run.
CREATE OR REPLACE TASK customer_segments_task
    WAREHOUSE = transform_wh
    AFTER retail.ops.product_scd2_task
AS
    CALL retail.ops.refresh_customer_segments();

-- Resume children before the root; suspend the root while changing the graph.
ALTER TASK product_scd2_task SUSPEND;
ALTER TASK customer_segments_task RESUME;
ALTER TASK product_scd2_task RESUME;

CALL refresh_customer_segments();
SELECT segment, COUNT(*) AS customers, ROUND(AVG(monetary), 0) AS avg_revenue
FROM retail.marts.customer_segments GROUP BY segment ORDER BY avg_revenue DESC;
