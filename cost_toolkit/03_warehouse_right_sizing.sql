-- Right-sizing signals per warehouse, last 14 days.
--   High queued load        -> scale out (multi-cluster) or up
--   Heavy remote spilling   -> scale up (queries run out of memory)
--   Low running load        -> scale down or lower AUTO_SUSPEND
WITH load AS (
    SELECT
        warehouse_name,
        AVG(avg_running)                 AS avg_running,
        AVG(avg_queued_load)             AS avg_queued,
        MAX(avg_queued_load)             AS peak_queued
    FROM snowflake.account_usage.warehouse_load_history
    WHERE start_time >= DATEADD(day, -14, CURRENT_DATE())
    GROUP BY warehouse_name
),
spill AS (
    SELECT
        warehouse_name,
        ANY_VALUE(warehouse_size)                                     AS warehouse_size,
        COUNT(*)                                                      AS queries,
        COUNT_IF(bytes_spilled_to_local_storage > 0)                  AS queries_spilling_local,
        COUNT_IF(bytes_spilled_to_remote_storage > 0)                 AS queries_spilling_remote,
        ROUND(SUM(bytes_spilled_to_remote_storage) / POWER(1024, 3), 2) AS remote_spill_gb,
        ROUND(MEDIAN(execution_time) / 1000, 2)                       AS median_exec_s
    FROM snowflake.account_usage.query_history
    WHERE start_time >= DATEADD(day, -14, CURRENT_DATE()) AND warehouse_name IS NOT NULL
    GROUP BY warehouse_name
)
SELECT
    s.warehouse_name,
    s.warehouse_size,
    s.queries,
    ROUND(l.avg_running, 2)  AS avg_running,
    ROUND(l.avg_queued, 2)   AS avg_queued,
    s.queries_spilling_remote,
    s.remote_spill_gb,
    s.median_exec_s,
    CASE
        WHEN s.queries_spilling_remote > 0.05 * s.queries THEN 'Scale UP: >5% of queries spill to remote storage'
        WHEN l.avg_queued > 0.5                           THEN 'Scale OUT: sustained queueing, add clusters'
        WHEN l.avg_running < 0.2 AND s.median_exec_s < 1  THEN 'Scale DOWN or shorten AUTO_SUSPEND: mostly idle'
        ELSE 'OK'
    END AS recommendation
FROM spill AS s
LEFT JOIN load AS l ON s.warehouse_name = l.warehouse_name
ORDER BY s.remote_spill_gb DESC NULLS LAST;
