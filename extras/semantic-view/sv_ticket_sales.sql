-- A Snowflake semantic view: the same idea as our MetricFlow metrics, but stored inside Snowflake.
-- Tools that talk to Snowflake directly (for example Cortex Analyst) can use it.
-- The body is Snowflake's CREATE SEMANTIC VIEW syntax, not a select.
{{ config(materialized='semantic_view') }}

TABLES (
    orders AS {{ ref('fct_ticket_orders') }} PRIMARY KEY (order_id),
    festivals AS {{ ref('dim_festivals') }} PRIMARY KEY (festival_id)
)
RELATIONSHIPS (
    orders (festival_id) REFERENCES festivals
)
DIMENSIONS (
    orders.sales_channel AS sales_channel,
    orders.order_status AS order_status,
    festivals.festival_edition AS festival_edition
)
METRICS (
    orders.ticket_revenue AS SUM(CASE WHEN orders.order_status = 'completed' THEN orders.total_amount END),
    orders.tickets_sold AS SUM(CASE WHEN orders.order_status = 'completed' THEN orders.quantity END)
)
