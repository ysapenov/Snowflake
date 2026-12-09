-- The queries worth tuning: slowest, most-scanned, worst-pruned and failing, last 7 days.
SELECT
    query_id,
    user_name,
    warehouse_name,
    ROUND(total_elapsed_time / 1000, 1)                         AS elapsed_s,
    ROUND(queued_overload_time / 1000, 1)                       AS queued_s,
    ROUND(bytes_scanned / POWER(1024, 3), 2)                    AS scanned_gb,
    partitions_scanned,
    partitions_total,
    ROUND(partitions_scanned / NULLIF(partitions_total, 0), 2)  AS scan_ratio,  -- near 1 = no pruning
    ROUND(bytes_spilled_to_remote_storage / POWER(1024, 3), 2)  AS remote_spill_gb,
    execution_status,
    LEFT(query_text, 200)                                       AS query_preview
FROM snowflake.account_usage.query_history
WHERE start_time >= DATEADD(day, -7, CURRENT_DATE())
  AND query_type = 'SELECT'
ORDER BY total_elapsed_time DESC
LIMIT 50;

-- Failure hot spots
SELECT error_code, ANY_VALUE(error_message) AS example_error, COUNT(*) AS failures
FROM snowflake.account_usage.query_history
WHERE start_time >= DATEADD(day, -7, CURRENT_DATE()) AND execution_status = 'FAIL'
GROUP BY error_code
ORDER BY failures DESC;
