with source as (

    select * from {{ source('cashless', 'purchases') }}

)

select
    purchase_id,
    customer_id,                                 -- NULL when the wristband was never registered to an account
    vendor_id,
    festival_id,
    terminal_id,
    lower(payment_status) as payment_status,     -- raw mixes completed / Completed
    {{ cents_to_dollars('amount_cents') }} as amount,    -- raw is in cents
    purchased_at,
    synced_at
from source
where terminal_id <> 'TEST-00'    -- test terminal: zero-value rows that are not real purchases
  and amount_cents > 0            -- a purchase cannot be negative; refunds have their own status
