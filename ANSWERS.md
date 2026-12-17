# Homework 1: answers

## 1. Problems in the raw data

List each problem you found in the raw `vendors` and `purchases` tables and what you did about it.

List each problem you found in the raw `vendors` and `purchases` tables and what you did about it.

| Table | Column | Problem | What I did, and in which model |
|---|---|---|---|
| purchases | vendor_id | 309 rows (9 IDs, 99001–99009) reference vendor_ids that do not exist in `vendors`. Checked hypotheses: not test data (none on TEST-00), not vendors missing from `vendors` (each 99xxx ID is scattered across ~1 terminal per sale and dozens of real vendors), and not shared terminals (no real terminal is ever used by two vendors). For all 309 rows, the vendor number in `terminal_id` (T###-##) exists in `vendors` and matches the purchase's festival, so the vendor_id itself was corrupted. | `stg_cashless__purchases`: joined to the vendors source and repaired `vendor_id` with the vendor number parsed from `terminal_id` when the raw value has no match (`COALESCE`). Kept the original as `vendor_id_raw` and added an `is_vendor_id_repaired` flag. Tested with `not_null` + `relationships` to `stg_cashless__vendors`, and `assert_purchases_festival_matches_vendor`. |
| purchases | terminal_id | 19 rows come from a test terminal (`TEST-00`), spread across 19 different vendors and all $0. It is the only value that does not follow the T###-## format. | `stg_cashless__purchases`: added an `is_test_terminal` flag using the `is_test_terminal` macro (matches any terminal starting with TEST, so future test accounts are also caught). `fct_purchases`: excluded test-terminal rows. Tests: `assert_purchases_terminal_id_format` (all non-test terminals are T###-##) and `warn_new_test_terminals` (warns if a test terminal other than TEST-00 appears). |
| purchases | amount_cents | 19 rows have a $0 amount, all on the test terminal. | Removed from `fct_purchases` by the test-terminal exclusion. `assert_zero_amount_only_on_test_terminal` (on staging) confirms $0 amounts only come from test terminals. |
| purchases | amount_cents | 28 rows have negative amounts (27 `completed`, 1 `refunded`). Not refunds (7,945 real refunds are stored as positive), not one faulty device (28 terminals, 26 vendors, 8 festivals), and only 2 of 28 match an earlier positive purchase. Their size matches normal purchases ($6–$70, median $12), so the sign is most likely wrong. | `stg_cashless__purchases`: converted to dollars as `amount = ABS(amount_cents) / 100.0` and added an `is_amount_sign_corrected` flag. `assert_purchases_have_positive_amount` passes on `fct_purchases`. |
| purchases | payment_status | Inconsistent capitalization: `completed`, `Completed`, `refunded`. | `stg_cashless__purchases`: standardized with `LOWER(TRIM(payment_status))`. Tested with `accepted_values` ['completed', 'refunded']. |
| purchases | customer_id | 6,212 rows have a NULL customer_id. | Kept as-is in `stg_cashless__purchases` and `fct_purchases` (likely purchases not linked to a customer account). No value imputed; the rows remain valid sales. |
| vendors | vendor_category | 11 variants of 4 categories due to case and trailing whitespace (e.g. `Food`, `food`, `FOOD `). | `stg_cashless__vendors`: standardized with `LOWER(TRIM(vendor_category))`, giving `food`, `drinks`, `merch`, `services`. Tested with `not_null` (+ `accepted_values` at warn severity). |

I also added row-count and row-level reconciliation tests confirming `fct_purchases` contains every non-test raw purchase exactly once via the creation of two tests: `assert_fct_purchases_row_count_matches_raw` and `assert_fct_purchases_complete_vs_raw`. These check the whole pipeline rather than a raw-data problem.

## 2. Grain and row counts

- Grain of `fct_purchases` (one row per ...): one row per purchase_id, enforced grain in fct_purchases.yml and verified grain and completeness to show nothing is missing or extra
- Number of rows in the raw `purchases` table: 312,251
- Number of rows in my `fct_purchases`: 312,232
- If the two numbers are different, why: 19 rows with terminal_id = 'TEST-00', test data was removed from final fct table via `WHERE NOT p.is_test_terminal` as they are not real sales.

## 3. The failing relationships test

- Which test failed, and how many rows failed:
- What is wrong with those rows:
- What I decided to do, and why:
## 3. The failing relationships test

- Which test failed, and how many rows failed: The `relationships` test on `stg_cashless__purchases.vendor_id` → `stg_cashless__vendors.vendor_id`. It failed with **309 rows**: purchases whose `vendor_id` (9 distinct values, 99001–99009) does not exist in `vendors`.

- What is wrong with those rows: The `vendor_id` values are invalid, not the purchases themselves. I tested four explanations:

        1. Test transactions? No: none of the 309 rows are on the `TEST-00` terminal.

        2. Vendors missing from the `vendors` table? No: a real vendor would use a few terminals
            repeatedly, but each 99xxx ID appears on a different terminal for almost every sale
            (e.g. 99001: 27 purchases on 27 terminals belonging to 26 different vendors).

        3. Two vendors sharing a terminal? No: across all ~312k valid purchases, no real terminal
            is ever used by more than one vendor.

        4. Corrupted vendor_id? Yes: in every valid purchase, the number inside `terminal_id`
            (T**301**-01) equals the `vendor_id`. For all 309 failing rows, that terminal vendor
            exists in `vendors` and belongs to the same festival as the purchase. The terminal is
            reliable; the `vendor_id` was overwritten with an invalid 99xxx value.

- What I decided to do, and why: I repaired the value in `stg_cashless__purchases` instead of dropping the rows: when the raw `vendor_id` has no match in `vendors`, it is replaced with the vendor number parsed from `terminal_id` (`COALESCE(valid vendor_id, vendor number from T###-##)`). This is a transformation rather than a filter out because these are real sales. Dropping 309 purchases that meet this criteria from the raw source would understate revenue, and the terminal gives a reliable, verified way to recover the vendor.
As is custom, I still kept the raw and the custom transformed value in the table -- the original value is kept in `vendor_id_raw` and repaired rows are flagged with `is_vendor_id_repaired`, so the fix can be reviewed or reversed.
The `relationships` test now passes with 0 failing rows (309 repaired, 0 still orphaned). It stays in place to catch any future invalid vendor_ids, and `assert_purchases_terminal_id_format` protects the T###-## format the repair depends on.

## 4. Purchases without a customer

- How many rows in `fct_purchases` have no `customer_id`: 6,212

    method:
    ```sql
    SELECT COUNT(*) FROM DATAEXPERT_STUDENT.ATP524.FCT_PURCHASES WHERE customer_id IS NULL;
    ```
- Why I kept them: it was one of two business facts defined by `homework-1.md`; it means the customer did not register their bracelet to their account but can still spend their money at festival.
- Why there is no `not_null` test on that column: we need to keep these rows as it is real money being spent and valid purchases

## 5. Answers from spend_by_vendor_category

- At Tidal Bloom 2026, the vendor category with the highest spend, and the amount:
- The festival edition with the lowest total spend, and the amount:

## 6. AI assistants (optional)

- Did you use an AI assistant? For what? Yes, when I had questions on methods or dbt concepts; or to speed up formatting error reviews after build. Snowflake CoCo. It also helped me create the proper assert for the list of things I identified in querying to explore the raw data in CoCo.

- One thing it got wrong, or that you changed: it wanted to hard code many values that existed today creating too strict of tests (e.g. 'TEST-00' explicitly); thus, I corrected and advised to use one definition and reference it everywhere. For example,

            1. added new macro: `macros/is_test_terminal.sql`

            2. used  macro in staging: in `stg_cashless__purchases.sql`:
                    Original method:
                        r.terminal_id = 'TEST-00' AS is_test_terminal,
                    New revised method from my review and guidance:
                        {{ is_test_terminal('r.terminal_id') }} AS is_test_terminal,

            3. created new test for it with `warn_new_test_terminals.sql`