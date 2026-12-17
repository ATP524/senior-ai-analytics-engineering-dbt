-- $0 purchases should only come from the test terminal_id; terminal_id is T###-## except test terminals (TEST%, see macros/is_test_terminal.sql)
SELECT
    purchase_id,
    terminal_id,
    amount
FROM {{ ref('stg_cashless__purchases') }}
WHERE amount = 0
  AND NOT is_test_terminal