with source as (

    select * from {{ source('ticketing', 'ticket_orders') }}

),

deduplicated as (

    -- Some orders were loaded twice, so order_id is not unique in the raw table.
    -- Keep one row per order: the most recently loaded one.
    select *
    from source
    qualify row_number() over (partition by order_id order by _loaded_at desc) = 1

)

select
    order_id,
    customer_id,
    festival_id,
    ticket_type_id,
    quantity,
    {{ cents_to_dollars('total_amount_cents') }} as total_amount,    -- raw is in cents
    discount_code,
    lower(order_status) as order_status,           -- raw mixes completed / Completed / COMPLETED
    sales_channel,
    ordered_at,
    refunded_at
from deduplicated
