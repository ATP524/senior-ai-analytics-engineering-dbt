with customers as (

    select * from {{ ref('stg_ticketing__customers') }}

),

orders as (

    select * from {{ ref('stg_ticketing__ticket_orders') }}

),

customer_orders as (

    -- one row per customer, so the join below cannot multiply customers
    select
        customer_id,
        min(ordered_at) as first_ordered_at,
        count(*) as number_of_orders,
        count(distinct festival_id) as festival_editions_ordered
    from orders
    group by customer_id

)

select
    customers.customer_id,
    customers.first_name,
    customers.last_name,
    customers.email,
    customers.country,
    customers.birth_date,
    customers.created_at,
    customers.marketing_opt_in,
    customer_orders.first_ordered_at,
    coalesce(customer_orders.number_of_orders, 0) as number_of_orders,
    coalesce(customer_orders.festival_editions_ordered, 0) as festival_editions_ordered
from customers
left join customer_orders
    on customers.customer_id = customer_orders.customer_id
