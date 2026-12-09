-- Pipelines: task failures, Snowpipe load errors and Dynamic Table lag, last 7 days.
SELECT name, state, COUNT(*) AS runs, ANY_VALUE(error_message) AS example_error
FROM snowflake.account_usage.task_history
WHERE scheduled_time >= DATEADD(day, -7, CURRENT_DATE())
GROUP BY name, state
ORDER BY name, state;

SELECT pipe_name, table_name, status, COUNT(*) AS files, SUM(row_count) AS rows_loaded,
       ANY_VALUE(first_error_message) AS example_error
FROM snowflake.account_usage.copy_history
WHERE last_load_time >= DATEADD(day, -7, CURRENT_DATE())
GROUP BY ALL
ORDER BY files DESC;

-- Dynamic tables that miss their freshness target
SELECT name, target_lag_sec, maximum_lag_sec, time_within_target_lag_ratio
FROM TABLE(retail.information_schema.dynamic_tables())
ORDER BY time_within_target_lag_ratio;

-- Resource monitor headroom
SHOW RESOURCE MONITORS;
