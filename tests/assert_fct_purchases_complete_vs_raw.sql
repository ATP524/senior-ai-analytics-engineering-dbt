-- Row-level reconciliation between raw purchases and fct_purchases.
-- Each returned row is a purchase_id that is missing, unexpected, or a leaked test transaction.
-- By design, using source() to access the raw table instead of ref() to access the staging table. This ensures that the test is not affected by any transformations in staging, and that it is testing the raw data against the fact table.
-- Thus, it checks the whole pipeline from raw to fact, and if staging ever filters out a row that should have been included in the fact table, this test will catch it.
WITH raw_purchases AS (
    SELECT purchase_id, terminal_id
    FROM {{ source('cashless', 'purchases') }} --raw table
),

fct AS (
    SELECT purchase_id
    FROM {{ ref('fct_purchases') }}
),

-- real purchases that should be in the fact table but are not
-- completeness check
missing_from_fct AS (
    SELECT r.purchase_id, 'missing_from_fct' AS issue
    FROM raw_purchases AS r
    LEFT JOIN fct AS f
        ON r.purchase_id = f.purchase_id
WHERE NOT {{ is_test_terminal('terminal_id') }}
      AND f.purchase_id IS NULL
),

-- fact rows with no matching raw purchase (e.g. created by a bad join)
not_in_raw AS (
    SELECT f.purchase_id, 'not_in_raw' AS issue
    FROM fct AS f
    LEFT JOIN raw_purchases AS r
        ON f.purchase_id = r.purchase_id
    WHERE r.purchase_id IS NULL
),

-- test-terminal transactions that should have been excluded
test_rows_leaked AS (
    SELECT f.purchase_id, 'test_row_leaked' AS issue
    FROM fct AS f
    INNER JOIN raw_purchases AS r
        ON f.purchase_id = r.purchase_id
    WHERE {{ is_test_terminal('r.terminal_id') }}
)

SELECT * FROM missing_from_fct
UNION ALL
SELECT * FROM not_in_raw
UNION ALL
SELECT * FROM test_rows_leaked
