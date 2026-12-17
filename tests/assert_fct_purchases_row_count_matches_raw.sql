-- fct_purchases should contain every raw purchase except test-terminal (TEST-00) transactions.
-- Returns one row when the counts differ; zero rows means the test passes.
WITH expected AS (
    SELECT COUNT(*) AS row_count
    FROM {{ source('cashless', 'purchases') }}
    WHERE NOT {{ is_test_terminal('terminal_id') }}
),

actual AS (
    SELECT COUNT(*) AS row_count
    FROM {{ ref('fct_purchases') }}
)

SELECT
    expected.row_count AS expected_rows,
    actual.row_count AS actual_rows,
    actual.row_count - expected.row_count AS difference
FROM expected
CROSS JOIN actual
WHERE expected.row_count <> actual.row_count