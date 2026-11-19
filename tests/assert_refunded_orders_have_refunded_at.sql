-- A singular test is a query that returns the rows that are WRONG.
-- The test passes when the query returns no rows.
--
-- Rule: a refunded order must have a refund timestamp, and only refunded orders may have one.

select
    order_id,
    order_status,
    refunded_at
from {{ ref('fct_ticket_orders') }}
where (order_status = 'refunded' and refunded_at is null)
   or (order_status <> 'refunded' and refunded_at is not null)
