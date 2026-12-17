WITH purchases_data AS (
    SELECT * FROM {{ source('cashless', 'purchases') }}
),

-- valid vendor_ids, used to detect and repair orphaned ones
vendors AS (
    SELECT vendor_id FROM {{ source('cashless', 'vendors') }}
)

SELECT
    r.purchase_id,
    r.customer_id,
    r.vendor_id AS vendor_id_raw,
    -- orphaned vendor_ids (99xxx) repaired from the vendor number in terminal_id (T###-##)
    COALESCE(
        v.vendor_id,
        TRY_TO_NUMBER(REGEXP_SUBSTR(r.terminal_id, '^T(\\d+)-', 1, 1, 'e'))
    ) AS vendor_id,
    v.vendor_id IS NULL AS is_vendor_id_repaired,
    r.festival_id,
    -- 28 rows have negative amounts on completed sales; treated as sign errors
    ABS(r.amount_cents) / 100.0 AS amount,
    r.amount_cents < 0 AS is_amount_sign_corrected,
    LOWER(TRIM(r.payment_status)) AS payment_status,
    r.terminal_id,
    {{ is_test_terminal('r.terminal_id') }} AS is_test_terminal,
    r.purchased_at,
    r.synced_at
FROM purchases_data AS r
LEFT JOIN vendors AS v
    ON r.vendor_id = v.vendor_id