-- purpose: the staging models that transform the raw cashless system tables into a more usable format for marts (fact and dimension tables)
-- clean up the raw data, e.g. convert cents to dollars, lowercase text, trim whitespace, flag negative amounts, flag test terminals


WITH raw_data AS (
SELECT * FROM {{ source('cashless', 'vendors') }}
)

SELECT
    vendor_id,
    festival_id,
    lower(trim(vendor_name)) AS vendor_name,
    lower(trim(vendor_category)) AS vendor_category,
    commission_rate
FROM raw_data
