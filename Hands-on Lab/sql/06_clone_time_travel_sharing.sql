-- Step 6: zero-copy cloning, Time Travel and Data Sharing.

-- Cloning
CREATE TABLE epam_lab.data_mart.h_orders_dev CLONE epam_lab.data_mart.h_orders;
-- Zero-copy clone, under 1 second.

-- Time Travel: drop and undrop
DROP TABLE epam_lab.data_mart.h_orders_dev;
SELECT * FROM epam_lab.data_mart.h_orders_dev LIMIT 10;  -- fails: table no longer exists

UNDROP TABLE epam_lab.data_mart.h_orders_dev;
SELECT * FROM epam_lab.data_mart.h_orders_dev LIMIT 10;  -- works again

-- Data Sharing: reader account
create managed account reader_acct
    admin_name = '<admin_user>', admin_password = '<password>' ,
    type = reader;

-- Then: CREATE SHARE, grant usage on the database/schema/tables, and add the reader account to the share.
