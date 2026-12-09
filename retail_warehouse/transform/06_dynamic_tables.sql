-- 06 · Marts as Dynamic Tables: declare the SELECT and a freshness target,
-- Snowflake works out incremental refreshes and the dependency graph.

USE ROLE retail_engineer;
USE WAREHOUSE transform_wh;
USE SCHEMA retail.marts;

-- Line-grain fact. Product cost comes from the SCD2 dimension (05), as it was on the order date.
CREATE OR REPLACE DYNAMIC TABLE fct_sales
    TARGET_LAG = DOWNSTREAM
    WAREHOUSE = transform_wh
AS
SELECT
    i.order_item_id,
    o.order_id,
    o.order_date,
    o.store_id,
    o.customer_id,
    i.product_id,
    p.category,
    o.order_status,
    i.quantity,
    i.quantity * i.unit_price                                                         AS line_value,
    IFF(o.order_status = 'completed', i.quantity * i.unit_price, 0)                  AS net_sales,
    IFF(o.order_status = 'completed', i.quantity * (i.unit_price - p.unit_cost), 0)  AS net_profit,
    IFF(o.order_status = 'returned', i.quantity * i.unit_price, 0)                   AS returns_value
FROM retail.staging.stg_order_items AS i
INNER JOIN retail.staging.stg_orders AS o ON i.order_id = o.order_id
INNER JOIN retail.marts.dim_product_history AS p
    ON i.product_id = p.product_id
    AND o.order_date >= p.valid_from::DATE
    AND o.order_date < COALESCE(p.valid_to::DATE, '9999-12-31'::DATE);

-- Daily store x category aggregate for Power BI (import mode friendly). This one sets the lag.
CREATE OR REPLACE DYNAMIC TABLE fct_sales_daily
    TARGET_LAG = '15 minutes'
    WAREHOUSE = transform_wh
AS
SELECT
    f.order_date,
    f.store_id,
    s.store_name,
    s.state,
    s.channel,
    f.category,
    COUNT(DISTINCT f.order_id) AS orders,
    SUM(f.quantity)            AS units,
    SUM(f.net_sales)           AS net_sales,
    SUM(f.net_profit)          AS net_profit,
    SUM(f.returns_value)       AS returns_value
FROM fct_sales AS f
INNER JOIN retail.staging.stg_stores AS s ON f.store_id = s.store_id
GROUP BY ALL;

-- Monitor refreshes: mode chosen, duration, rows changed.
SELECT name, state, refresh_action, refresh_trigger,
       DATEDIFF(second, refresh_start_time, refresh_end_time) AS seconds,
       statistics:numInsertedRows::INT AS rows_inserted
FROM TABLE(information_schema.dynamic_table_refresh_history())
ORDER BY refresh_start_time DESC
LIMIT 20;
