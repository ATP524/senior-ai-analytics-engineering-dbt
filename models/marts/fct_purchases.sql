-- Grain: one row per cashless purchase (one tap of a wristband on a vendor terminal).

with purchases as (

    select * from {{ ref('stg_cashless__purchases') }}

)

select
    -- keys
    purchase_id,
    customer_id,    -- NULL for wristbands that were never registered. Kept on purpose: the money is real.
    vendor_id,      -- a few rows point to vendors missing from the vendors table. Kept, see fct_purchases.yml.
    festival_id,
    terminal_id,

    -- what happened
    payment_status,
    purchased_at,
    synced_at,

    -- numbers
    amount
from purchases
