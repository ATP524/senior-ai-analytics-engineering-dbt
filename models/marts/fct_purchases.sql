-- Grain: one row per cashless purchase (one tap of a wristband on a vendor terminal).
--
-- Incremental: after the first build, each run only reads the purchases that arrived recently.
--   * We filter on synced_at (when the row reached the warehouse), not on purchased_at (when it
--     happened). Terminals go offline and sync late, so an old purchase can arrive today.
--   * We go back 3 days from the newest row we have, as a safety window.
--   * unique_key makes dbt MERGE: a row we already have is updated, not inserted a second time.
{{ config(
    materialized='incremental',
    unique_key='purchase_id'
) }}

with purchases as (

    select * from {{ ref('stg_cashless__purchases') }}

)

select
    -- keys
    purchase_id,
    customer_id,    -- NULL for wristbands that were never registered. Kept on purpose: the money is real.
    vendor_id,      -- a few rows point to vendors missing from the vendors table. Kept, see fct_purchases.yml.
    festival_id,
    terminal_id,

    -- what happened
    payment_status,
    purchased_at,
    synced_at,

    -- numbers
    amount
from purchases

{% if is_incremental() %}
-- This part only exists in the SQL when the table is already there and we are not doing a full refresh.
where synced_at > (select dateadd('day', -3, max(synced_at)) from {{ this }})
{% endif %}
