-- Step 3a: CORE_DWH layer, TPC-H tables in 3NF loaded as-is from the stage.
-- Decimal commas and DD.MM.YY dates are fixed during COPY with a SELECT transform.

CREATE OR REPLACE TABLE epam_lab.core_dwh.h_region
(
  r_regionkey INTEGER,
  r_name      CHAR(25),
  r_comment   VARCHAR(152)
);

COPY INTO epam_lab.core_dwh.h_region
FROM @epam_lab.public.azureblobstage
files = ( 'h_region.csv')
file_format = ( format_name= epam_lab.public.CSVFILEFORMAT );

CREATE OR REPLACE TABLE epam_lab.core_dwh.h_nation
(
  n_nationkey INTEGER not null,
  n_name      CHAR(27),
  n_regionkey INTEGER,
  n_comment   VARCHAR(155)
);

COPY INTO epam_lab.core_dwh.h_nation
FROM @epam_lab.public.azureblobstage
files = ( 'h_nation.dsv')
file_format = ( format_name= epam_lab.public.DSVFILEFORMAT );

CREATE OR REPLACE TABLE epam_lab.core_dwh.h_supplier
(
  s_suppkey   INTEGER not null,
  s_name      CHAR(25),
  s_address   VARCHAR(40),
  s_nationkey INTEGER,
  s_phone     CHAR(15),
  s_acctbal   FLOAT8,
  s_comment   VARCHAR(101)
);

COPY INTO epam_lab.core_dwh.h_supplier
FROM (
SELECT t.$1, t.$2, t.$3, t.$4, t.$5,
        replace(t.$6,',','.'),
        t.$7
FROM @epam_lab.public.azureblobstage/h_supplier.dsv AS t)
file_format = ( format_name= epam_lab.public.DSVFILEFORMAT );

CREATE OR REPLACE TABLE epam_lab.core_dwh.h_orders
(
  o_orderkey      INTEGER not null,
  o_custkey       INTEGER not null,
  o_orderstatus   CHAR(1),
  o_totalprice    FLOAT8,
  o_orderdate     DATE,
  o_orderpriority CHAR(15),
  o_clerk         CHAR(15),
  o_shippriority  INTEGER,
  o_comment       VARCHAR(79)
);

COPY INTO epam_lab.core_dwh.h_orders
FROM (
SELECT t.$1, t.$2, t.$3, replace(t.$4,',','.'),
    TO_DATE(t.$5,'DD.MM.YY'), t.$6, t.$7, t.$8, t.$9
FROM @epam_lab.public.azureblobstage/h_order.dsv AS t)
file_format = ( format_name= epam_lab.public.DSVFILEFORMAT );

CREATE OR REPLACE TABLE epam_lab.core_dwh.h_partsupp
(
  ps_partkey    INTEGER not null,
  ps_suppkey    INTEGER not null,
  ps_availqty   INTEGER,
  ps_supplycost FLOAT8 not null,
  ps_comment    VARCHAR(199)
);

COPY INTO epam_lab.core_dwh.h_partsupp
FROM (
SELECT t.$1, t.$2, t.$3,
        replace(t.$4,',','.'),
        t.$5
FROM @epam_lab.public.azureblobstage/h_partsupp.dsv AS t)

file_format = ( format_name= epam_lab.public.DSVFILEFORMAT );

CREATE OR REPLACE TABLE epam_lab.core_dwh.h_part
(
  p_partkey     INTEGER not null,
  p_name        VARCHAR(55),
  p_mfgr        CHAR(25),
  p_brand       CHAR(10),
  p_type        VARCHAR(25),
  p_size        INTEGER,
  p_container   CHAR(10),
  p_retailprice INTEGER,
  p_comment     VARCHAR(23)
);

COPY INTO epam_lab.core_dwh.h_part
FROM @epam_lab.public.azureblobstage
files = ( 'h_part.dsv')
file_format = ( format_name= epam_lab.public.DSVFILEFORMAT );

CREATE OR REPLACE TABLE epam_lab.core_dwh.h_customer
(
  c_custkey    INTEGER not null,
  c_name       VARCHAR(25),
  c_address    VARCHAR(40),
  c_nationkey  INTEGER,
  c_phone      CHAR(15),
  c_acctbal    FLOAT8,
  c_mktsegment CHAR(10),
  c_comment    VARCHAR(117)
);

COPY INTO epam_lab.core_dwh.h_customer
FROM (
SELECT t.$1, t.$2, t.$3, t.$4, t.$5,
        replace(t.$6,',','.'),
        t.$7, t.$8
FROM @epam_lab.public.azureblobstage/h_customer.dsv AS t)
file_format = ( format_name= epam_lab.public.DSVFILEFORMAT );

CREATE OR REPLACE TABLE epam_lab.core_dwh.h_lineitem
(
  l_orderkey      INTEGER not null,
  l_partkey       INTEGER not null,
  l_suppkey       INTEGER not null,
  l_linenumber    INTEGER not null,
  l_quantity      INTEGER not null,
  l_extendedprice FLOAT8 not null,
  l_discount      FLOAT8 not null,
  l_tax           FLOAT8 not null,
  l_returnflag    CHAR(1),
  l_linestatus    CHAR(1),
  l_shipdate      DATE,
  l_commitdate    DATE,

  l_receiptdate   DATE,
  l_shipinstruct  CHAR(25),
  l_shipmode      CHAR(10),
  l_comment       VARCHAR(44)
);

COPY INTO epam_lab.core_dwh.h_lineitem
FROM (
SELECT t.$1, t.$2, t.$3, t.$4, t.$5,
    replace(t.$6,',','.'),
    replace(t.$7,',','.'),
    replace(t.$8,',','.'),
    t.$9, t.$10,
    TO_DATE(t.$11,'DD.MM.YY'),
    TO_DATE(t.$12,'DD.MM.YY'),
    TO_DATE(t.$13,'DD.MM.YY'),
    t.$14, t.$15, t.$16
FROM @epam_lab.public.azureblobstage/h_lineitem.dsv AS t)
file_format = ( format_name= epam_lab.public.DSVFILEFORMAT );
