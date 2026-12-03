with source as (

    select * from {{ source('cashless', 'vendors') }}

)

select
    vendor_id,
    festival_id,
    vendor_name,
    lower(trim(vendor_category)) as vendor_category,    -- raw mixes food / Food / 'FOOD ' (trailing space)
    commission_rate                                     -- share of each sale that Encore Live keeps (0.15 = 15%)
from source
