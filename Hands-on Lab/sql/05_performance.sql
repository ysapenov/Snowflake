-- Step 5: warehouse sizing, result cache and 3NF vs star schema.
-- Results: XL ran faster than XS, but XS compiled faster. A cached re-run was ~15x faster.
-- The star-schema query ran in 1.2s versus 1.6s on 3NF.

ALTER SESSION SET USE_CACHED_RESULT = FALSE;

-- 3NF (CORE_DWH)
SELECT epam_lab.core_dwh.h_nation.n_name,
        sum(l_extendedprice * (1 - l_discount)) as revenue
FROM epam_lab.core_dwh.h_lineitem,
       epam_lab.core_dwh.h_orders,
       epam_lab.core_dwh.h_customer,
       epam_lab.core_dwh.h_nation
WHERE l_orderkey = o_orderkey
        and l_orderkey = o_orderkey
        and l_shipdate <= date '1998-12-01'
        and o_custkey = c_custkey
        and c_nationkey = n_nationkey
group by n_name
order by revenue desc;

-- Star schema (DATA_MART)
SELECT epam_lab.data_mart.h_orders.n_name,
        sum(l_extendedprice * (1 - l_discount)) as revenue
FROM epam_lab.data_mart.h_lineitem,
       epam_lab.data_mart.h_orders
WHERE l_orderkey = o_orderkey
        and l_orderkey = o_orderkey
        and l_shipdate <= date '1998-12-01'
group by n_name
order by revenue desc;
