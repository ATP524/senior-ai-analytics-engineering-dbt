WITH purchase_data AS (
    SELECT * FROM {{ ref('stg_cashless__purchases') }}
),

vendors AS (
    SELECT * FROM {{ ref('stg_cashless__vendors') }}
)

SELECT
    p.purchase_id,
    p.customer_id,
    p.vendor_id,
    p.festival_id,
    p.terminal_id,
    p.purchased_at,
    DATE(p.purchased_at) AS purchase_date,
    p.payment_status,
    p.amount,
    p.is_vendor_id_repaired,
    p.is_amount_sign_corrected,
    -- business metric: the festival's commission on each sale
    p.amount * v.commission_rate AS commission_amount
FROM purchase_data AS p
LEFT JOIN vendors AS v
    ON p.vendor_id = v.vendor_id
-- business rule: test-terminal transactions ($0, TEST-00) are not real sales
WHERE NOT p.is_test_terminal