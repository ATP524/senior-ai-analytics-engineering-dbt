with ticket_types as (

    select * from {{ ref('stg_ticketing__ticket_types') }}

)

select
    ticket_type_id,
    festival_id,
    ticket_type_name,
    access_level,
    price,
    days_valid,
    days_valid = 1 as is_day_pass
from ticket_types
