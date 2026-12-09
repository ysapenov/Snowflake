-- Step 2: file formats for the TPC-H extracts in Azure Blob Storage.
-- The external stage (@epam_lab.public.azureblobstage) was created in the UI with a SAS token, not included here.

create file format EPAM_LAB.PUBLIC.DSVfileformat
    TYPE = 'CSV'
    FIELD_DELIMITER = '|'
    SKIP_HEADER = 1 --one header row
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'

    ;
create file format EPAM_LAB.PUBLIC.CSVfileformat
    TYPE = 'CSV'--csv for comma separated files
    SKIP_HEADER = 1 --one header row
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    ;
