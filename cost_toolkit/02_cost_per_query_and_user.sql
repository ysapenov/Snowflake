-- Who and what spends the credits: compute cost attributed to each query, rolled up
-- by user and by query pattern (parameterized hash groups the same query with different literals).
SET credit_price_usd = 3.00;

-- By user
SELECT
    user_name,
    COUNT(*)                                                 AS queries,
    ROUND(SUM(credits_attributed_compute), 3)                AS credits,
    ROUND(SUM(credits_attributed_compute) * $credit_price_usd, 2) AS est_cost_usd
FROM snowflake.account_usage.query_attribution_history
WHERE start_time >= DATEADD(day, -30, CURRENT_DATE())
GROUP BY user_name
ORDER BY credits DESC;

-- Top 20 recurring query patterns by cost
SELECT
    a.query_parameterized_hash,
    ANY_VALUE(q.query_text)                                  AS sample_query,
    COUNT(*)                                                 AS runs,
    ROUND(SUM(a.credits_attributed_compute), 3)              AS credits,
    ROUND(AVG(q.total_elapsed_time) / 1000, 1)               AS avg_seconds
FROM snowflake.account_usage.query_attribution_history AS a
INNER JOIN snowflake.account_usage.query_history AS q ON a.query_id = q.query_id
WHERE a.start_time >= DATEADD(day, -30, CURRENT_DATE())
GROUP BY a.query_parameterized_hash
ORDER BY credits DESC
LIMIT 20;
