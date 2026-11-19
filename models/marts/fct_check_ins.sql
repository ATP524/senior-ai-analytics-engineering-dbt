-- Grain: one row per ticket per festival day (the first time that ticket entered on that day).

with check_ins as (

    select * from {{ ref('stg_ticketing__check_ins') }}

),

orders as (

    select * from {{ ref('stg_ticketing__ticket_orders') }}

)

select
    -- keys
    check_ins.check_in_id,
    check_ins.order_id,
    check_ins.ticket_number,
    check_ins.festival_id,
    orders.customer_id,       -- the customer who bought the ticket, not always the person at the gate
    orders.ticket_type_id,

    -- what happened
    check_ins.festival_date,
    check_ins.checked_in_at,
    check_ins.gate
from check_ins
join orders
    on check_ins.order_id = orders.order_id
