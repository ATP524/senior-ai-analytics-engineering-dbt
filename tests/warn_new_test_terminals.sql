{{ config(severity='warn') }}

-- Flags test terminals other than the known TEST-00, so new test accounts are noticed.
-- They are already excluded from fct_purchases; this only reports them.
SELECT
    terminal_id,
    COUNT(*) AS purchase_rows,
    SUM(amount) AS total_amount
FROM {{ ref('stg_cashless__purchases') }}
WHERE is_test_terminal
  AND terminal_id <> 'TEST-00'
GROUP BY 1