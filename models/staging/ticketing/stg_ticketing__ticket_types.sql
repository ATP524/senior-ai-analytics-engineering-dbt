with source as (

    select * from {{ source('ticketing', 'ticket_types') }}

)

select
    ticket_type_id,
    festival_id,
    ticket_type_name,
    access_level,
    {{ cents_to_dollars('price_cents') }} as price,    -- raw is in cents
    days_valid
from source
