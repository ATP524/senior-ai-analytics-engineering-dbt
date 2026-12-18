-- Cashless spend per festival edition and vendor category.
--
-- Grain: one row per festival edition per vendor category.
-- Only completed purchases count as spend: refunded purchases were reversed and
-- are not money the vendor kept, so they are excluded before we count or sum.
--
-- Built on the marts layer (fct_purchases, dim_vendors) and dim_festivals.
-- It deliberately does NOT read staging models, so all cleaning rules already
-- applied in staging/fct_purchases (test-terminal removal, sign correction,
-- vendor_id repair) are inherited rather than repeated here.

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
    -- Festival edition: dim_festivals has one row per festival_id, and
    -- festival_name + edition_year identifies that edition (e.g. "Tidal Bloom", 2026).
    festivals.festival_name,
    festivals.edition_year,
    -- Vendor category comes from the vendor dimension: food, drinks, merch, services.
    vendors.vendor_category,
    -- count(*) counts completed purchase rows in the group. Because we filtered
    -- to completed purchases first, refunded rows are not counted here either.
    count(*) as purchases,
    -- fct_purchases.amount is already in dollars (staging converted from cents).
    sum(purchases.amount) as total_spend
from purchases
-- Join on vendor_id: dim_vendors is unique on vendor_id, so each purchase matches
-- exactly one vendor row and no row is duplicated by the join.
join vendors
    on purchases.vendor_id = vendors.vendor_id
-- Join on festival_id: dim_festivals is unique on festival_id for the same reason.
join festivals
    on purchases.festival_id = festivals.festival_id
-- Only completed purchases count as spend.
where purchases.payment_status = 'completed'
-- Grouping by festival_name + edition_year is grouping by festival edition,
-- because that pair is unique per festival_id.
group by festivals.festival_name, festivals.edition_year, vendors.vendor_category
order by festivals.edition_year, festivals.festival_name, vendors.vendor_category
