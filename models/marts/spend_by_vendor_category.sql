-- How much do people spend on site, and on what?
-- Grain: one row per festival edition per vendor category. Completed purchases only.

with purchases as (

    select * from {{ ref('fct_purchases') }}

),

vendors as (

    select * from {{ ref('dim_vendors') }}

),

festivals as (

    select * from {{ ref('dim_festivals') }}

)

select
    festivals.festival_name,
    festivals.edition_year,
    coalesce(vendors.vendor_category, 'unknown') as vendor_category,    -- purchases whose vendor is missing
    count(*) as purchases,
    sum(purchases.amount) as total_spend
from purchases
join festivals
    on purchases.festival_id = festivals.festival_id
left join vendors
    on purchases.vendor_id = vendors.vendor_id
where purchases.payment_status = 'completed'
group by 1, 2, 3
order by festivals.edition_year, festivals.festival_name, total_spend desc
