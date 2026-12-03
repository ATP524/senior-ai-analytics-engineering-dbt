-- One row per day. MetricFlow needs a table like this to group metrics by day, week, month or year.
-- 2024-01-01 to 2027-12-31.

select
    dateadd('day', row_number() over (order by seq4()) - 1, '2024-01-01'::date) as date_day
from table(generator(rowcount => 1461))
