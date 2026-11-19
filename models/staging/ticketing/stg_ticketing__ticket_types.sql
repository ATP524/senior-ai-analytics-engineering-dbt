with source as (

    select * from {{ source('ticketing', 'ticket_types') }}

)

select
    ticket_type_id,
    festival_id,
    ticket_type_name,
    access_level,
    price_cents / 100.0 as price,    -- raw is in cents
    days_valid
from source
