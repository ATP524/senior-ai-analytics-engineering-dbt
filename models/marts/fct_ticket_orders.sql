-- Grain: one row per ticket order.

with orders as (

    select * from {{ ref('stg_ticketing__ticket_orders') }}

),

festivals as (

    select * from {{ ref('stg_ticketing__festivals') }}

)

select
    -- keys
    orders.order_id,
    orders.customer_id,
    orders.festival_id,
    orders.ticket_type_id,

    -- what happened
    orders.order_status,
    orders.sales_channel,
    orders.discount_code,
    orders.ordered_at,
    orders.refunded_at,
    datediff('day', orders.ordered_at, festivals.start_date) as days_before_festival,

    -- numbers
    orders.quantity,
    orders.total_amount
from orders
join festivals
    on orders.festival_id = festivals.festival_id
