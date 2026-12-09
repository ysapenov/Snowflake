-- Credits and estimated cost per warehouse per day, last 30 days.
-- Set your contract price per credit first.
SET credit_price_usd = 3.00;

SELECT
    DATE_TRUNC(day, start_time)                       AS usage_day,
    warehouse_name,
    ROUND(SUM(credits_used_compute), 2)               AS compute_credits,
    ROUND(SUM(credits_used_cloud_services), 2)        AS cloud_services_credits,
    ROUND(SUM(credits_used) * $credit_price_usd, 2)   AS est_cost_usd
FROM snowflake.account_usage.warehouse_metering_history
WHERE start_time >= DATEADD(day, -30, CURRENT_DATE())
GROUP BY ALL
ORDER BY usage_day DESC, est_cost_usd DESC;
