with source as (

    select * from {{ source('ticketing', 'customers') }}

)

select
    customer_id,
    first_name,
    last_name,
    lower(trim(email)) as email,    -- raw has upper-case emails and emails padded with spaces

    -- The same country is spelled in several ways in raw. Map every spelling to one 2-letter code.
    case
        when upper(country) in ('US', 'USA', 'U.S.', 'UNITED STATES') then 'US'
        when upper(country) in ('UK', 'GB', 'UNITED KINGDOM') then 'UK'
        when upper(country) in ('CA', 'CAN', 'CANADA') then 'CA'
        when upper(country) in ('PT', 'PORTUGAL') then 'PT'
        else upper(country)
    end as country,

    birth_date,
    created_at,
    marketing_opt_in
from source
