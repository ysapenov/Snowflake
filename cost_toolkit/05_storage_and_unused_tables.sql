-- Storage by table including Time Travel and Fail-safe, and tables nobody has read in 90 days.
SELECT
    table_catalog || '.' || table_schema || '.' || table_name      AS table_fqn,
    ROUND(active_bytes / POWER(1024, 3), 2)                         AS active_gb,
    ROUND(time_travel_bytes / POWER(1024, 3), 2)                    AS time_travel_gb,
    ROUND(failsafe_bytes / POWER(1024, 3), 2)                       AS failsafe_gb,
    ROUND(retained_for_clone_bytes / POWER(1024, 3), 2)             AS clone_retained_gb
FROM snowflake.account_usage.table_storage_metrics
WHERE NOT deleted
ORDER BY active_bytes + time_travel_bytes + failsafe_bytes DESC
LIMIT 50;

-- Candidates to drop or archive: large tables with no reads in 90 days.
WITH reads AS (
    SELECT obj.value:objectName::VARCHAR AS table_fqn, MAX(query_start_time) AS last_read
    FROM snowflake.account_usage.access_history,
        LATERAL FLATTEN(input => base_objects_accessed) AS obj
    WHERE query_start_time >= DATEADD(day, -90, CURRENT_DATE())
      AND obj.value:objectDomain::VARCHAR = 'Table'
    GROUP BY 1
)
SELECT
    t.table_catalog || '.' || t.table_schema || '.' || t.table_name AS table_fqn,
    ROUND(t.bytes / POWER(1024, 3), 2)                               AS size_gb,
    t.last_altered
FROM snowflake.account_usage.tables AS t
LEFT JOIN reads AS r
    ON UPPER(r.table_fqn) = UPPER(t.table_catalog || '.' || t.table_schema || '.' || t.table_name)
WHERE t.deleted IS NULL AND r.table_fqn IS NULL AND t.bytes > 0
ORDER BY t.bytes DESC;
