{{ config(severity='warn') }}
-- Purchases in the fact table must have a positive amount.
-- Zero-amount test transactions are excluded in fct_purchases;
-- negative amounts are sign-corrected in stg_cashless__purchases.
SELECT
    purchase_id,
    amount
FROM {{ ref('fct_purchases') }}
WHERE amount <= 0