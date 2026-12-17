SELECT
    vendor_name,
    festival_id,
    COUNT(*) AS rows_per_pair
FROM {{ ref('stg_cashless__vendors') }}
GROUP BY 1, 2
HAVING COUNT(*) > 1