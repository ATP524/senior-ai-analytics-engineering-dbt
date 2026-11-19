with festivals as (

    select * from {{ ref('stg_ticketing__festivals') }}

)

select
    festival_id,
    festival_name,
    edition_year,
    festival_name || ' ' || edition_year as festival_edition,    -- for example "Tidal Bloom 2026"
    city,
    country,
    start_date,
    end_date,
    daily_capacity
from festivals
