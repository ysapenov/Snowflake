-- 09 · Governance: tag PII, mask it by role, and restrict rows by region.
-- Requires Enterprise edition. Run as ACCOUNTADMIN (or a role with APPLY ... POLICY privileges).

USE ROLE accountadmin;
USE SCHEMA retail.governance;

-- Tags classify columns; the masking policy attaches to the tag, so any column tagged later is covered.
CREATE TAG IF NOT EXISTS pii ALLOWED_VALUES 'customer_id', 'email', 'phone'
    COMMENT = 'Personally identifiable information';

CREATE OR REPLACE MASKING POLICY mask_pii_string AS (val VARCHAR) RETURNS VARCHAR ->
    CASE
        WHEN IS_ROLE_IN_SESSION('RETAIL_ENGINEER') THEN val
        ELSE SHA2(val, 256)  -- analysts can still count and join on it, but can't read it
    END;

ALTER TAG pii SET MASKING POLICY mask_pii_string;
ALTER TABLE retail.raw.raw_orders MODIFY COLUMN customer_id SET TAG pii = 'customer_id';
ALTER DYNAMIC TABLE retail.marts.fct_sales MODIFY COLUMN customer_id SET TAG pii = 'customer_id';

-- Row access: each analyst role sees only its states; a mapping table drives it.
CREATE OR REPLACE TABLE region_access (role_name VARCHAR, state VARCHAR);
INSERT INTO region_access VALUES
    ('RETAIL_ANALYST', 'IN'),
    ('RETAIL_ANALYST', 'IL'),
    ('RETAIL_ANALYST', 'OH'),
    ('RETAIL_ANALYST', 'NA');  -- online channel

CREATE OR REPLACE ROW ACCESS POLICY rap_store_state AS (store_state VARCHAR) RETURNS BOOLEAN ->
    IS_ROLE_IN_SESSION('RETAIL_ENGINEER')
    OR EXISTS (
        SELECT 1 FROM retail.governance.region_access AS r
        WHERE r.state = store_state AND IS_ROLE_IN_SESSION(r.role_name)
    );

ALTER DYNAMIC TABLE retail.marts.fct_sales_daily ADD ROW ACCESS POLICY rap_store_state ON (state);

-- Where is PII, and what protects it?
SELECT object_name, column_name, tag_value
FROM TABLE(retail.information_schema.tag_references_all_columns('retail.raw.raw_orders', 'table'));

SELECT policy_name, policy_kind, ref_entity_name, ref_column_name
FROM TABLE(retail.information_schema.policy_references(policy_name => 'retail.governance.mask_pii_string'));
