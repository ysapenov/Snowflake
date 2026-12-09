-- Step 3c: incremental CORE_DWH -> DATA_MART automation.
-- Pattern per table: STREAM captures new rows -> stored PROCEDURE inserts them into the mart -> TASK runs every 30 min only when the stream has data.

CREATE OR REPLACE STREAM epam_lab.core_dwh.h_orders_stream on table epam_lab.core_dwh.h_orders;
CREATE OR REPLACE PROCEDURE epam_lab.core_dwh.DWH_TO_MART_ORDERS()
RETURNS VARCHAR
LANGUAGE SQL
AS
BEGIN
    INSERT INTO epam_lab.DATA_MART.h_orders
    SELECT o.o_orderkey, o.o_custkey, o.o_orderstatus, o.o_totalprice, o.o_orderdate, o.o_orderpriority, o.o_clerk,
o.o_shippriority, o.o_comment, c.c_name, c.c_address, n.n_name, r.r_name, r.r_comment, n.n_comment, c.c_phone,
c.c_acctbal, c.c_mktsegment, c.c_comment
    FROM epam_lab.core_dwh.h_orders_stream AS o LEFT OUTER JOIN
    epam_lab.core_dwh.h_customer AS c ON o.o_custkey = c.c_custkey LEFT OUTER JOIN
    epam_lab.core_dwh.h_nation AS n ON c.c_nationkey = n.n_nationkey LEFT OUTER JOIN
    epam_lab.core_dwh.h_region AS r ON n.n_regionkey = r.r_regionkey;
END;
CREATE OR REPLACE TASK epam_lab.core_dwh.DWH_TO_MART_ORDERS_task
warehouse = COMPUTE_WH
schedule = '30 minute'
when
  system$stream_has_data('epam_lab.core_dwh.h_ORDERS_stream')
as
CALL epam_lab.core_dwh.DWH_TO_MART_ORDERS();
ALTER TASK epam_lab.core_dwh.DWH_TO_MART_ORDERS_task RESUME;

CREATE OR REPLACE STREAM epam_lab.core_dwh.h_partsupp_stream on table epam_lab.core_dwh.h_partsupp;
CREATE OR REPLACE PROCEDURE epam_lab.core_dwh.DWH_TO_MART_PARTSUPP()
RETURNS VARCHAR
LANGUAGE SQL
AS
BEGIN
    INSERT INTO epam_lab.DATA_MART.h_PARTSUPP
    SELECT ps.ps_partkey, p.p_name, p.p_mfgr, p.p_brand, p.p_type, p.p_size, p.p_container, p.p_retailprice, p.p_comment,
ps.ps_suppkey, s.s_name, s.s_address, n.n_name, r.r_name, r.r_comment, n.n_comment, s.s_phone, s.s_acctbal, s.s_comment,
ps.ps_availqty, ps.ps_supplycost, ps.ps_comment, concat(ps.ps_partkey,ps.ps_suppkey) AS ps_partsuppkey
    FROM epam_lab.core_dwh.h_PARTSUPP_STREAM AS ps LEFT OUTER JOIN
    epam_lab.core_dwh.h_part AS p ON ps.ps_partkey = p.p_partkey LEFT OUTER JOIN
    epam_lab.core_dwh.h_supplier AS s ON ps.ps_suppkey = s.s_suppkey LEFT OUTER JOIN
    epam_lab.core_dwh.h_nation AS n ON s.s_nationkey = n.n_nationkey LEFT OUTER JOIN
    epam_lab.core_dwh.h_region AS r ON n.n_regionkey = r.r_regionkey;
END;
CREATE OR REPLACE TASK epam_lab.core_dwh.DWH_TO_MART_PARTSUPP_task
warehouse = COMPUTE_WH
schedule = '30 minute'
when
  system$stream_has_data('epam_lab.core_dwh.h_PARTSUPP_stream')

as
CALL epam_lab.core_dwh.DWH_TO_MART_PARTSUPP();
ALTER TASK epam_lab.core_dwh.DWH_TO_MART_PARTSUPP_task RESUME;

CREATE OR REPLACE STREAM epam_lab.core_dwh.h_lineitem_stream on table epam_lab.core_dwh.h_lineitem;
CREATE OR REPLACE PROCEDURE epam_lab.core_dwh.DWH_TO_MART_LINEITEM()
RETURNS VARCHAR
LANGUAGE SQL
AS
BEGIN
    INSERT INTO epam_lab.DATA_MART.h_LINEITEM
    SELECT l_orderkey, l_partkey, l_suppkey, l_linenumber, l_quantity, l_extendedprice, l_discount, l_tax, l_returnflag,
l_linestatus, l_shipdate, l_commitdate, l_receiptdate, l_shipinstruct, l_shipmode, l_comment, concat(l_partkey,l_suppkey) AS
l_partsuppkey
    FROM epam_lab.core_dwh.h_LINEITEM_STREAM;
END;
CREATE OR REPLACE TASK epam_lab.core_dwh.DWH_TO_MART_LINEITEM_task
warehouse = COMPUTE_WH
schedule = '30 minute'
when
  system$stream_has_data('epam_lab.core_dwh.h_LINEITEM_stream')
as
CALL epam_lab.core_dwh.DWH_TO_MART_LINEITEM();
ALTER TASK epam_lab.core_dwh.DWH_TO_MART_LINEITEM_task RESUME;

call system$wait(70);
