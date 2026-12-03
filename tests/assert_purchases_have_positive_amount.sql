-- Returns the rows that are wrong: a purchase must have an amount above zero.
-- Zero-value rows come from the test terminal, negative rows are terminal errors.
-- Both are removed in stg_cashless__purchases; this test makes sure they never come back.

select
    purchase_id,
    amount
from {{ ref('fct_purchases') }}
where amount <= 0
