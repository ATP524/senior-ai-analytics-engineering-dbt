select
    festival_id,
    festival_name,
    edition_year,
    city,
    country,
    start_date,
    end_date,
    daily_capacity
from {{ source('ticketing', 'festivals') }}
