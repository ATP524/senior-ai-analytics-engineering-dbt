WITH vendor_data as (

    select * from {{ ref('stg_cashless__vendors') }}

)

select
    vendor_id,
    festival_id,
    vendor_name,
    vendor_category,
    commission_rate
from vendor_data