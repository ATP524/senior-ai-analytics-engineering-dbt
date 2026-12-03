-- How much do people spend on site, per day?
-- Grain: one row per festival edition per day. Completed purchases only.

with purchases as (

    select * from {{ ref('fct_purchases') }}

),

festivals as (

    select * from {{ ref('dim_festivals') }}

)

select
    festivals.festival_id,
    festivals.festival_name,
    festivals.edition_year,
    purchases.purchased_at::date as purchase_date,
    datediff('day', festivals.start_date, purchases.purchased_at::date) + 1 as festival_day,    -- 1 = Friday
    count(*) as purchases,
    sum(purchases.amount) as total_spend,
    round(avg(purchases.amount), 2) as average_purchase
from purchases
join festivals
    on purchases.festival_id = festivals.festival_id
where purchases.payment_status = 'completed'
group by 1, 2, 3, 4, 5
