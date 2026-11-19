with source as (

    select * from {{ source('ticketing', 'check_ins') }}

)

select
    check_in_id,
    order_id,
    ticket_number,    -- 1, 2, 3... the position of the ticket inside its order
    festival_id,
    festival_date,
    checked_in_at,
    gate
from source
