SELECT p.purchase_id
FROM {{ ref('fct_purchases') }} AS p
INNER JOIN {{ ref('dim_vendors') }} AS v
    ON p.vendor_id = v.vendor_id
WHERE p.festival_id <> v.festival_id