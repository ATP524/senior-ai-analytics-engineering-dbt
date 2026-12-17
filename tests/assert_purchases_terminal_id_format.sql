--Staging is the better place to test this rather than mart because the custom vendor_id repair depends on this format. The repair pulls the vendor number out of T###-##.
--If a terminal_id arrives in another format, the repair returns NULL.
--Testing format in staging catches the problem at its source, in the same layer as the repair that relies on it.
-- every terminal_id is T###-## except test terminals (TEST%, see macros/is_test_terminal.sql)
SELECT
    purchase_id,
    terminal_id
FROM {{ ref('stg_cashless__purchases') }}
WHERE NOT REGEXP_LIKE(terminal_id, '^T\\d{3}-\\d{2}$')
  AND NOT is_test_terminal