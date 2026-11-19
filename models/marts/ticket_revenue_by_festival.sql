-- How much ticket revenue did each festival edition make?
-- Only completed orders count: refunded and cancelled orders are not revenue.

with orders as (

    select * from {{ ref('stg_ticketing__ticket_orders') }}

),

festivals as (

    select * from {{ ref('stg_ticketing__festivals') }}

),

ticket_types as (

    select * from {{ ref('stg_ticketing__ticket_types') }}

)

select
    festivals.festival_name,
    festivals.edition_year,
    count(orders.order_id) as orders,
    sum(orders.quantity) as tickets_sold,
    sum(orders.total_amount) as ticket_revenue,
    sum(case when ticket_types.access_level = 'vip' then orders.total_amount else 0 end) as vip_ticket_revenue
from orders
join festivals
    on orders.festival_id = festivals.festival_id
join ticket_types
    on orders.ticket_type_id = ticket_types.ticket_type_id
where orders.order_status = 'completed'
group by festivals.festival_name, festivals.edition_year
order by festivals.edition_year, festivals.festival_name
