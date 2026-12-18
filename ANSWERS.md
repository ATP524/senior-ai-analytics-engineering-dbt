# Homework 1: answers

## 1. Problems in the raw data

List each problem you found in the raw `vendors` and `purchases` tables and what you did about it.

| Table | Column | Problem | What I did, and in which model | Evidence |
|---|---|---|---|---|
| purchases | vendor_id | 309 rows (9 IDs, 99001–99009) reference vendor_ids that do not exist in `vendors`. Checked hypotheses: not test data (none on TEST-00), not vendors missing from vendors (real vendors each use exactly 3 terminals with a median of 403 sales per terminal; each 99xxx ID appears on 24–43 other vendors' terminals,  belonging to 22–40 different real vendors, about 1 sale each), and not shared terminals (no real terminal is ever used by two vendors). For all 309 rows, the number extracted from `terminal_id` (the `###` in `T###-##`) exists as a `vendor_id` in `vendors`, and that vendor's `festival_id` matches the purchase's `festival_id`, so the `vendor_id` itself was corrupted. Therefore, given a purchase is one tap on a vendor's payment terminal, even when the vendor_id field is wrong, the terminal_id can identify whose sale it was. | `stg_cashless__purchases`: joined to the vendors source and repaired `vendor_id` with the vendor number parsed from `terminal_id` when the raw value has no match (`COALESCE`). Kept the original as `vendor_id_raw` and added an `is_vendor_id_repaired` flag. Tested with `not_null` + `relationships` to `stg_cashless__vendors`, and `assert_purchases_festival_matches_vendor`. | [Q1.1](#q11) · [Q1.2](#q12) · [Q1.3](#q13) · [Q1.4](#q14) · [Q1.5](#q15) · [Q1.6](#q16) · [Q1.7](#q17) |
| purchases | terminal_id | 19 rows come from a test terminal (`TEST-00`), spread across 19 different vendors and all $0. It is the only value that does not follow the T###-## format. | `stg_cashless__purchases`: added an `is_test_terminal` flag using the `is_test_terminal` macro (matches any terminal starting with TEST, so future test accounts are also caught). `fct_purchases`: excluded test-terminal rows. Tested with `assert_purchases_terminal_id_format` (all non-test terminals are T###-##) and `warn_new_test_terminals` (warns if a test terminal other than TEST-00 appears). | [Q2.1](#q21) · [Q2.2](#q22) · [Q2.3](#q23) |
| purchases | amount_cents | 19 rows have a $0 amount, all on the test terminal. | Removed from `fct_purchases` by the test-terminal exclusion. Tested with `assert_zero_amount_only_on_test_terminal` (on staging) confirms $0 amounts only come from test terminals. | [Q3.1](#q31) |
| purchases | amount_cents | 28 rows have negative amounts (27 completed, 1 refunded). They are not refunds (refunds are marked by status, and 7,945 of 7,946 refunds are stored as positive), not concentrated in any single source: no terminal, vendor or day holds more than 4 of the 28 rows, and negatives are spread across festivals in proportion to each festival's purchase volume (e.g. the largest festival has 18% of all purchases and 21% of negatives, 6 rows versus about 5 expected), and probably not reversals (only 2 of 28 have a matching positive purchase with the same customer, vendor and amount). Their absolute size matches normal purchases (6–70, median $12), so the sign is most likely wrong. | `stg_cashless__purchases`: converted to dollars as `amount = ABS(amount_cents) / 100.0` and added an `is_amount_sign_corrected` flag. `assert_purchases_have_positive_amount` passes on `fct_purchases`. | [Q4.1](#q41) · [Q4.2](#q42) · [Q4.2b](#q42b)  · [Q4.2c](#q42c) · [Q4.3](#q43) |
| purchases | payment_status | Inconsistent capitalization: `completed`, `Completed`, `refunded`. | `stg_cashless__purchases`: standardized with `LOWER(TRIM(payment_status))`. Tested with `accepted_values` ['completed', 'refunded']. | [Q5.1](#q51) |
| purchases | customer_id | 6,212 rows have a NULL customer_id. | Kept as-is in `stg_cashless__purchases` and `fct_purchases` (likely purchases not linked to a customer account). No value imputed; the rows remain valid sales. | [Q5.1](#q51) |
| vendors | vendor_category | 11 variants of 4 categories due to case and trailing whitespace (e.g. `Food`, `food`, `FOOD `). | `stg_cashless__vendors`: standardized with `LOWER(TRIM(vendor_category))`, giving `food`, `drinks`, `merch`, `services`. Tested with `not_null` (+ `accepted_values` at warn severity). | [Q6.1](#q61) · [Q6.2](#q62) |

Pipeline checks on the final models (not raw-data problems): [Q7.1](#q71) · [Q7.2](#q72) · [Q7.3](#q73)

---

I also added row-count and row-level reconciliation tests confirming `fct_purchases` contains every non-test raw purchase exactly once via the creation of two tests: `assert_fct_purchases_row_count_matches_raw` and `assert_fct_purchases_complete_vs_raw`. These check the whole pipeline rather than a raw-data problem.

## 2. Grain and row counts

- Grain of `fct_purchases` (one row per ...): one row per purchase_id, enforced grain in fct_purchases.yml and verified grain and completeness to show nothing is missing or extra
- Number of rows in the raw `purchases` table: 312,251
- Number of rows in my `fct_purchases`: 312,232
- If the two numbers are different, why: 19 rows with terminal_id = 'TEST-00', test data was removed from final fct table via `WHERE NOT p.is_test_terminal` as they are not real sales.

---
## 3. The failing relationships test

- Which test failed, and how many rows failed: The `relationships` test on `stg_cashless__purchases.vendor_id` → `stg_cashless__vendors.vendor_id`. It failed with **309 rows**: purchases whose `vendor_id` (9 distinct values, 99001–99009) does not exist in `vendors`.

- yaml addition to test:
    ```yaml
      - name: vendor_id_raw
        tests:
          - relationships:
              arguments:
                to: ref('stg_cashless__vendors')
                field: vendor_id
    ```
- dbt test --select stg_cashless__purchases
    - output:
    ```bash
        Failed test  relationships_stg_cashless__purchases_vendor_id_raw__vendor_id__ref_stg_cashless__vendors_ (models/staging/cashless/stg_cashless__purchases.yml:32:13) [3 of 14 in 1.19s]

    ================================ Test Failures==============================================================================
    Test failed (309 failed row(s)): relationships_stg_cashless__purchases_vendor_id_raw__vendor_id__ref_stg_cashless__vendors_

    ================================ Execution Summary ==========================================================================
    Finished 'test' with 1 error for target 'dev' [3.4s]
    Processed: 14 tests
    Summary: 14 total | 13 success | 1 error
    ```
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
    - Answer: vendor_category = merch, with a total of 6,713 purchases and merch category total spend = $345,905; since only 'completed' status is considered as defined by business.

        - note: If both purchase_status would be considered total spend = $354,265, defining spend as all purchases, payment_status IN 'refunded', 'completed'.
    ```sql
    SELECT
        v.vendor_category,
        SUM(p.amount) AS total_spend
    FROM DATAEXPERT_STUDENT.ATP524.FCT_PURCHASES AS p
    JOIN DATAEXPERT_STUDENT.ATP524.DIM_VENDORS AS v
        ON p.vendor_id = v.vendor_id
    JOIN DATAEXPERT_STUDENT.ATP524.DIM_FESTIVALS AS f
        ON p.festival_id = f.festival_id
    WHERE f.festival_edition = 'Tidal Bloom 2026'
    GROUP BY 1
    ORDER BY total_spend DESC
    LIMIT 1;
    ```
- The festival edition with the lowest total spend, and the amount:
    - Answer: Neon Pines 2026 | $428,936.

        - `festival_edition` field lives in the `dim_festivals` table; thus, the `fct_purchases` schema built needs to be joined to that table on `festival_id`.

- **code method:**

    ```sql
    SELECT
    --REGEXP_REPLACE(festival_edition, '\\s+\\d{4}$', '') AS festival_name, --method for just festival_name, no year
    f.festival_edition,
    SUM(p.amount) AS total_spend
    FROM DATAEXPERT_STUDENT.ATP524.FCT_PURCHASES AS p
    JOIN DATAEXPERT_STUDENT.ATP524.DIM_FESTIVALS AS f
        ON p.festival_id = f.festival_id
    GROUP BY 1
    ORDER BY total_spend ASC
    LIMIT 1;
    ```

## 6. AI assistants (optional)

- Did you use an AI assistant? For what? Yes, when I had questions on methods or dbt concepts; or to speed up formatting error reviews after build. Snowflake CoCo. It also helped me create the proper assert for the list of things I identified in querying to explore the raw data in CoCo.

- One thing it got wrong, or that you changed: it wanted to hard code many values that existed today creating too strict of tests (e.g. 'TEST-00' explicitly); thus, I corrected and advised to use one definition and reference it everywhere. For example,

    ```text
    1. added new macro: `macros/is_test_terminal.sql`

    2. used  macro in staging: in `stg_cashless__purchases.sql`:
        Original method:
                r.terminal_id = 'TEST-00' AS is_test_terminal,
        New revised method from my review and guidance:
                {{ is_test_terminal('r.terminal_id') }} AS is_test_terminal,

    3. created new test for it with `warn_new_test_terminals.sql`
    ```

## Appendix: Query evidence

Each query was run against the raw tables `DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES` / `VENDORS` (or the built models in `DATAEXPERT_STUDENT.ATP524`). Each entry lists the hypothesis or question it tests, the SQL, and the result.

### Q1: purchases.vendor_id (orphan vendor IDs)

#### Q1.1

**Question:** Do any purchases reference a vendor_id that does not exist in vendors?
**Test:** Referential integrity check (anti-join).

```sql
SELECT
    p.vendor_id,
    COUNT(*) AS purchase_rows
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES AS p
LEFT JOIN DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS AS v
    ON p.vendor_id = v.vendor_id
WHERE v.vendor_id IS NULL
GROUP BY p.vendor_id
ORDER BY p.vendor_id;
```

**Result:** 9 orphan vendor_ids (99001–99009), 309 purchase rows. Valid vendor_ids run 301–524.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

#### Q1.2

**Hypothesis:** The orphan rows are test transactions.
**Prediction if true:** orphan rows would be on the `TEST-00` terminal.

```sql
SELECT
    IFF(v.vendor_id IS NULL, 'orphan', 'matched') AS vendor_match,
    p.terminal_id ILIKE '%TEST%' AS is_test_terminal,
    COUNT(*) AS purchase_rows,
    COUNT(DISTINCT p.terminal_id) AS terminals
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES AS p
LEFT JOIN DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS AS v
    ON p.vendor_id = v.vendor_id
GROUP BY 1, 2
HAVING vendor_match = 'orphan' OR is_test_terminal;
```

**Result:** All 309 orphan rows are on 234 regular `T###-##` terminals; none are on `TEST-00`. All 19 `TEST-00` rows have valid vendor_ids. **Rejected.**

[↩ Back to Problems table](#1-problems-in-the-raw-data)

#### Q1.3

**Question:** Does the vendor number inside terminal_id identify the vendor?
**Test:** Segment comparison. Does the `###` in `T###-##` equal `vendor_id` for normal rows, and does it point to a real vendor for orphan rows?

```sql
SELECT
    IFF(v.vendor_id IS NULL, 'orphan', 'matched') AS vendor_match,
    TRY_TO_NUMBER(REGEXP_SUBSTR(p.terminal_id, '^T(\\d+)-', 1, 1, 'e')) = p.vendor_id AS terminal_matches_vendor,
    TRY_TO_NUMBER(REGEXP_SUBSTR(p.terminal_id, '^T(\\d+)-', 1, 1, 'e'))
        IN (SELECT vendor_id FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS) AS terminal_vendor_exists,
    COUNT(*) AS purchase_rows
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES AS p
LEFT JOIN DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS AS v
    ON p.vendor_id = v.vendor_id
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3;
```

**Result:**

| vendor_match | terminal_matches_vendor | terminal_vendor_exists | rows |
|---|---|---|---|
| matched | TRUE | TRUE | 311,923 |
| matched | NULL (TEST-00) | NULL | 19 |
| orphan | FALSE | TRUE | 309 |

The rule "terminal number = vendor_id" holds for every normal row. All 309 orphans break it, but their terminal number always points to a real vendor.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

#### Q1.4

**Hypothesis:** The 99xxx IDs are real vendors that are missing from the `vendors` table.
**Prediction if true:** each 99xxx ID would behave like a real vendor: a few terminals of its own, with many sales on each.
**Prediction if the IDs are corrupted:** each would be scattered across many other vendors' terminals, with only one or two sales on each.

**a) Baseline: how do real vendors use terminals, compared with the 99xxx IDs?**

```sql
WITH per_vendor AS (
    SELECT
        IFF(v.vendor_id IS NULL, 'orphan 99xxx', 'real vendor') AS segment,
        p.vendor_id,
        COUNT(*) AS purchases,
        COUNT(DISTINCT p.terminal_id) AS terminals
    FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES AS p
    LEFT JOIN DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS AS v
        ON p.vendor_id = v.vendor_id
    WHERE p.terminal_id <> 'TEST-00'
    GROUP BY 1, 2
)
SELECT
    segment,
    COUNT(*) AS vendor_ids,
    MIN(terminals) AS min_terminals,
    MAX(terminals) AS max_terminals,
    ROUND(MIN(purchases / terminals)) AS min_purchases_per_terminal,
    ROUND(MEDIAN(purchases / terminals)) AS median_purchases_per_terminal,
    ROUND(MAX(purchases / terminals), 1) AS max_purchases_per_terminal
FROM per_vendor
GROUP BY 1;
```

| Segment | Vendor IDs | Terminals per vendor | Purchases per terminal (min / median / max) |
|---|---|---|---|
| real vendor | 224 | exactly 3 | 62 / 403 / 2,170 |
| orphan 99xxx | 9 | 24–43 | 1 / 1 / 1.1 |

**b) Detail: whose terminals do the 99xxx IDs appear on?**

```sql
SELECT
    p.vendor_id,
    COUNT(*) AS purchase_rows,
    COUNT(DISTINCT p.terminal_id) AS distinct_terminals,
    COUNT(DISTINCT TRY_TO_NUMBER(REGEXP_SUBSTR(p.terminal_id, '^T(\\d+)-', 1, 1, 'e'))) AS distinct_terminal_vendors
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES AS p
LEFT JOIN DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS AS v
    ON p.vendor_id = v.vendor_id
WHERE v.vendor_id IS NULL
GROUP BY 1
ORDER BY 1;
```

Each 99xxx ID appears on 24–43 terminals belonging to 22–40 different real vendors (e.g. 99001: 27 purchases on 27 terminals belonging to 26 vendors). A few terminals record two orphan purchases. These are two separate purchases (distinct `purchase_id`s at different times), not one purchase split across rows; `purchase_id` is unique ([Q5.1](#q51)).

**c) Example: who normally uses a terminal that recorded orphan purchases?**

```sql
SELECT
    p.vendor_id AS recorded_vendor_id,
    v.vendor_name,
    v.festival_id AS vendor_festival_id,
    COUNT(DISTINCT p.purchase_id) AS purchases,
    ARRAY_AGG(DISTINCT p.festival_id) AS purchase_festival_ids,
    MIN(p.purchased_at) AS first_purchase,
    MAX(p.purchased_at) AS last_purchase
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES AS p
LEFT JOIN DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS AS v
    ON p.vendor_id = v.vendor_id
WHERE p.terminal_id = 'T399-03'
GROUP BY 1, 2, 3
ORDER BY purchases DESC;
```

| Recorded vendor_id | Vendor | Purchases | Festival | When |
|---|---|---|---|---|
| 399 | Grove Bar | 726 | 4 | Aug 22–24, 2025 |
| 99009 | (not in vendors) | 2 | 4 | Aug 22, 2025 |
| 99001 | (not in vendors) | 1 | 4 | Aug 23, 2025 |

**Result:** **Rejected.** Every real vendor uses exactly 3 terminals with hundreds of sales on each. The 99xxx IDs use 24–43 of *other vendors'* terminals with about 1 sale each. For example, Grove Bar's terminal `T399-03` recorded 726 Grove Bar sales plus 3 sales labeled 99009/99001 on the same festival and days. The 99xxx values are corrupted labels on real vendors' sales, not missing vendors.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

#### Q1.5

**Hypothesis:** Two vendors can share the same terminal.
**Prediction if true:** valid vendors would also share terminals.

```sql
SELECT
    p.terminal_id,
    COUNT(DISTINCT p.vendor_id) AS vendors_on_terminal
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES AS p
JOIN DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS AS v
    ON p.vendor_id = v.vendor_id
GROUP BY 1
HAVING COUNT(DISTINCT p.vendor_id) > 1;
```

**Result:** Only `TEST-00` (19 vendors). Every real terminal is used by exactly one vendor across ~312k valid purchases. **Rejected.**

[↩ Back to Problems table](#1-problems-in-the-raw-data)

#### Q1.6

**Question:** Does the terminal's vendor belong to the same festival as the purchase?
**Test:** Consistency check. If the terminal is the reliable source, its vendor's `festival_id` should equal the purchase's `festival_id`.

```sql
WITH base AS (
    SELECT
        p.*,
        IFF(v.vendor_id IS NULL, 'orphan', 'matched') AS segment,
        TRY_TO_NUMBER(REGEXP_SUBSTR(p.terminal_id, '^T(\\d+)-', 1, 1, 'e')) AS terminal_vendor_id
    FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES AS p
    LEFT JOIN DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS AS v
        ON p.vendor_id = v.vendor_id
)
SELECT
    b.segment,
    COUNT(*) AS purchase_rows,
    COUNT(DISTINCT b.festival_id) AS festivals,
    COUNT_IF(tv.festival_id = b.festival_id) AS terminal_vendor_same_festival,
    COUNT_IF(tv.festival_id <> b.festival_id) AS terminal_vendor_other_festival
FROM base AS b
LEFT JOIN DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS AS tv
    ON b.terminal_vendor_id = tv.vendor_id
GROUP BY 1
ORDER BY 1;
```

**Result:** Orphan rows span all 8 festivals, yet 309 of 309 have a terminal vendor in the same festival as the purchase (0 mismatches; matched rows: 311,923 same, 0 other). **Supports:** the terminal is reliable and the vendor_id is corrupted.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

#### Q1.7

**Question:** Does the repair produce valid vendor_ids for every row?
**Test:** Validate the `COALESCE` repair logic before putting it into the model.

```sql
WITH cleaned AS (
    SELECT
        p.vendor_id AS vendor_id_raw,
        COALESCE(
            v.vendor_id,
            TRY_TO_NUMBER(REGEXP_SUBSTR(p.terminal_id, '^T(\\d+)-', 1, 1, 'e'))
        ) AS vendor_id,
        v.vendor_id IS NULL AS is_vendor_id_repaired
    FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES AS p
    LEFT JOIN DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS AS v
        ON p.vendor_id = v.vendor_id
)
SELECT
    c.is_vendor_id_repaired,
    COUNT(*) AS purchase_rows,
    COUNT_IF(c.vendor_id IS NULL) AS still_null,
    COUNT_IF(v2.vendor_id IS NULL) AS still_orphan_after_repair
FROM cleaned AS c
LEFT JOIN DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS AS v2
    ON c.vendor_id = v2.vendor_id
GROUP BY 1;
```

**Result:** 309 rows repaired and 311,942 unchanged, with 0 still NULL and 0 still orphaned.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

### Q2: purchases.terminal_id (test terminal and format)

#### Q2.1

**Question:** Which terminal_id values fail the T###-## pattern?
**Test:** Format check.

```sql
SELECT
    terminal_id,
    COUNT(*) AS purchase_rows,
    COUNT(DISTINCT vendor_id) AS vendors,
    MIN(purchased_at) AS first_seen,
    MAX(purchased_at) AS last_seen
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES
WHERE terminal_id IS NULL
   OR NOT REGEXP_LIKE(terminal_id, '^T\\d+-\\d+$')
GROUP BY 1
ORDER BY 2 DESC;
```

**Result:** Only `TEST-00`: 19 rows, 19 different vendors, from 2025-05-16 to 2026-08-21. No NULLs.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

#### Q2.2

**Question:** Is the format exactly 3 digits and 2 digits?
**Test:** `\d+` would accept `T5-1`, so check the digit lengths.

```sql
SELECT
    LENGTH(REGEXP_SUBSTR(terminal_id, '^T(\\d+)-', 1, 1, 'e')) AS vendor_digits,
    LENGTH(REGEXP_SUBSTR(terminal_id, '-(\\d+)$', 1, 1, 'e')) AS suffix_digits,
    COUNT(*) AS purchase_rows,
    COUNT(DISTINCT terminal_id) AS terminals
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES
GROUP BY 1, 2
ORDER BY 3 DESC;
```

**Result:** 312,232 rows on 672 terminals are exactly `T###-##`. The other 19 rows are `TEST-00`.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

#### Q2.3

**Question:** Would a general "TEST" pattern catch anything beyond TEST-00?
**Test:** Check that generalizing the test-terminal rule (the `is_test_terminal` macro) changes nothing today.

```sql
SELECT
    terminal_id,
    COUNT(*) AS purchase_rows,
    SUM(amount_cents) AS total_cents
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES
WHERE terminal_id ILIKE '%TEST%'
   OR terminal_id IS NULL
GROUP BY 1;
```

**Result:** Only `TEST-00`: 19 rows, $0 total.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

### Q3: purchases.amount_cents (zero and negative amounts by status)

#### Q3.1

**Question:** How do amount sign, payment status and test terminal relate?
**Test:** Segment the data by status, amount sign (−1 / 0 / +1) and test terminal.

```sql
SELECT
    LOWER(TRIM(payment_status)) AS status_clean,
    SIGN(amount_cents) AS amount_sign,
    terminal_id = 'TEST-00' AS is_test_terminal,
    COUNT(*) AS purchase_rows
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3;
```

**Result:**

| status | sign | test terminal | rows |
|---|---|---|---|
| completed | −1 | FALSE | 27 |
| completed | 0 | TRUE | 19 |
| completed | +1 | FALSE | 304,259 |
| refunded | −1 | FALSE | 1 |
| refunded | +1 | FALSE | 7,945 |

All 19 zero amounts are on the test terminal. Negative amounts are mostly `completed`, and refunds are normally stored as positive.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

### Q4: purchases.amount_cents (negative amounts)

#### Q4.1

**Hypothesis:** Negative amounts are real purchases with a flipped sign.
**Prediction if true:** their absolute size would look like normal purchases.

```sql
SELECT
    IFF(amount_cents < 0, 'negative', 'positive') AS segment,
    COUNT(*) AS purchase_rows,
    ROUND(AVG(ABS(amount_cents))) AS avg_abs_cents,
    MEDIAN(ABS(amount_cents)) AS median_abs_cents,
    MIN(ABS(amount_cents)) AS min_abs_cents,
    MAX(ABS(amount_cents)) AS max_abs_cents
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES
WHERE amount_cents <> 0
GROUP BY 1;
```

**Result:** Negatives: median $12, range $6–$70. Positives: median $14, range $5–$160. Similar distributions. **Supports** the sign-error hypothesis.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

#### Q4.2

**Hypotheses:** One faulty device or vendor, or reversals of earlier purchases.
**Predictions:** a faulty device would concentrate on a few terminals or vendors. A reversal would have a matching positive purchase (same customer, vendor and absolute amount).

```sql
WITH neg AS (
    SELECT * FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES WHERE amount_cents < 0
)
SELECT
    COUNT(*) AS neg_rows,
    COUNT(DISTINCT terminal_id) AS terminals,
    COUNT(DISTINCT vendor_id) AS vendors,
    COUNT(DISTINCT festival_id) AS festivals,
    COUNT(DISTINCT DATE(purchased_at)) AS days,
    MIN(amount_cents) AS min_cents,
    MAX(amount_cents) AS max_cents,
    COUNT_IF(EXISTS (
        SELECT 1 FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES p
        WHERE p.customer_id = neg.customer_id
          AND p.vendor_id = neg.vendor_id
          AND p.amount_cents = -neg.amount_cents
    )) AS has_matching_positive
FROM neg;
```

**Result:** 28 rows across 28 terminals, 26 vendors, 8 festivals and 15 days: no concentration, so the faulty-device hypothesis is **rejected**. Only 2 of 28 have a matching positive purchase, so the reversal hypothesis is **weak**.

#### Q4.2b
**Question:** Does any single terminal, vendor, festival or day account for most of the negative amounts?
**Test:** For each dimension, the largest number of the 28 rows held by one value.
**Result:** `terminal_id` (1/28, 4%), `vendor_id` ( 2/28, 7%), festival_id (6/28, 21%), purchase day (4/28, 14%). An even split assumes every festival is the same size, which isn't a valid assumption. Thus, if negatives happene at random, each festival's share of errors (negative purchase values) should match its share of all purchases. By doing this additional questioning and testing, the data reveals that nothing dominates, so the negatives are not driven by one faulty source.

***max share of negative-amount rows held by any single terminal_id/vendor_id/festival_id/purchase day:***
```sql
WITH neg AS (
    SELECT terminal_id, vendor_id, festival_id, DATE(purchased_at) AS purchase_day
    FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES
    WHERE amount_cents < 0
),
shares AS (
    SELECT 'terminal_id' AS dimension, COUNT(DISTINCT terminal_id) AS distinct_values,
           (SELECT MAX(c) FROM (SELECT COUNT(*) c FROM neg GROUP BY terminal_id)) AS max_rows_one_value FROM neg
    UNION ALL
    SELECT 'vendor_id', COUNT(DISTINCT vendor_id),
           (SELECT MAX(c) FROM (SELECT COUNT(*) c FROM neg GROUP BY vendor_id)) FROM neg
    UNION ALL
    SELECT 'festival_id', COUNT(DISTINCT festival_id),
           (SELECT MAX(c) FROM (SELECT COUNT(*) c FROM neg GROUP BY festival_id)) FROM neg
    UNION ALL
    SELECT 'purchase_day', COUNT(DISTINCT purchase_day),
           (SELECT MAX(c) FROM (SELECT COUNT(*) c FROM neg GROUP BY purchase_day)) FROM neg
)
SELECT dimension, distinct_values, max_rows_one_value,
       ROUND(100 * max_rows_one_value / 28, 0) AS max_share_pct
FROM shares
```
 ***Key takeaway:*** the negative are distributed in proportion to purchase volume, which is what random errors look like.
Even though Festival 6 appears "high" at 21%, it is simply the largest festival, 18.2% of all purchases. It's expected errors of negative purhcases, if random, (28 * share) is 5.1. Across the 8 distinct buckets of festival_id, every festival_id is within about 1.5 rows of its expected error count.


#### Q4.2c
**Question:** Does a festival's share of negative purchases (errors) match its share of all purchases?
**Test:** Instead of assuming an even-split baseline (rows spread evenly across buckets), let the data define what is normal, for each bucket compute expected share using overall population of purchases; compare actual to expected; account for sample size.

**Proprotional Comparison Approach: compare each festival's share of negative rows vs. its share of all purhcases:**

```sql
WITH by_festival AS (
    SELECT
        festival_id,
        COUNT(*) AS all_purchases,
        COUNT_IF(amount_cents < 0) AS negative_purchases
    FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES
    GROUP BY 1
)
SELECT
    festival_id,
    all_purchases,
    ROUND(100 * all_purchases / SUM(all_purchases) OVER (), 1) AS pct_of_all_purchases,
    negative_purchases,
    ROUND(100 * negative_purchases / SUM(negative_purchases) OVER (), 1) AS pct_of_negatives,
    ROUND(SUM(negative_purchases) OVER () * all_purchases / SUM(all_purchases) OVER (), 1) AS expected_negatives_if_random
FROM by_festival
ORDER BY festival_id
```

[↩ Back to Problems table](#1-problems-in-the-raw-data)

#### Q4.3

**Question:**  Does the fix make every fact-table amount positive?
**Test:** Validate `ABS()` plus the test-terminal exclusion before putting them into the models.

```sql
WITH stg AS (
    SELECT
        purchase_id,
        ABS(amount_cents) / 100.0 AS amount,
        amount_cents < 0 AS is_amount_sign_corrected,
        terminal_id = 'TEST-00' AS is_test_terminal
    FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES
),
fct AS (
    SELECT * FROM stg WHERE NOT is_test_terminal
)
SELECT
    (SELECT COUNT(*) FROM stg) AS stg_rows,
    (SELECT COUNT(*) FROM fct) AS fct_rows,
    (SELECT COUNT_IF(is_amount_sign_corrected) FROM fct) AS sign_corrected_rows,
    (SELECT COUNT(*) FROM fct WHERE amount <= 0) AS failing_rows;
```

**Result:** stg 312,251 rows; fct 312,232 rows; 28 sign-corrected; **0 failing rows**.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

### Q5: purchases column profile (payment_status, customer_id)

#### Q5.1

**Question:** Profile purchases: keys, NULLs, amounts and status values.
**Test:** Completeness and consistency profile across the table.

```sql
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT purchase_id) AS distinct_purchase_ids,
    COUNT_IF(purchase_id IS NULL) AS null_purchase_id,
    COUNT_IF(customer_id IS NULL) AS null_customer_id,
    COUNT_IF(festival_id IS NULL) AS null_festival_id,
    COUNT_IF(amount_cents IS NULL) AS null_amount,
    COUNT_IF(amount_cents < 0) AS negative_amount,
    COUNT_IF(amount_cents = 0) AS zero_amount,
    COUNT_IF(payment_status IS NULL) AS null_status,
    COUNT_IF(purchased_at IS NULL) AS null_purchased_at,
    COUNT_IF(synced_at < purchased_at) AS synced_before_purchased,
    ARRAY_AGG(DISTINCT payment_status) AS raw_statuses
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES;
```

**Result:** 312,251 rows with unique `purchase_id`s; **6,212 NULL `customer_id`**; 28 negative and 19 zero amounts; no `synced_at` before `purchased_at`; raw statuses **`completed`, `Completed`, `refunded`**.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

### Q6: vendors.vendor_category (inconsistent categories)

#### Q6.1

**Question:** Profile vendors: NULLs, names, commission rates and category values.
**Test:** Completeness and consistency profile across the table.

```sql
SELECT
    COUNT(*) AS total_rows,
    COUNT_IF(vendor_id IS NULL) AS null_vendor_id,
    COUNT_IF(festival_id IS NULL) AS null_festival_id,
    COUNT_IF(vendor_name IS NULL OR TRIM(vendor_name) = '') AS blank_name,
    COUNT_IF(vendor_name <> TRIM(vendor_name)) AS untrimmed_name,
    COUNT_IF(commission_rate IS NULL) AS null_commission,
    MIN(commission_rate) AS min_commission,
    MAX(commission_rate) AS max_commission,
    ARRAY_AGG(DISTINCT commission_rate) WITHIN GROUP (ORDER BY commission_rate) AS commission_values,
    ARRAY_AGG(DISTINCT vendor_category) AS categories
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS;
```

**Result:** 224 rows with no NULLs or blank names; commission rates are 0.10, 0.12, 0.15, 0.18; **11 category variants**: `Food`, `food`, `FOOD `, `drinks`, `Drinks`, `DRINKS `, `merch`, `Merch`, `MERCH `, `services`, `Services`.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

#### Q6.2

**Question:** Does LOWER(TRIM()) reduce the variants to 4 clean categories?
**Test:** Validate the staging transformation.

```sql
SELECT vendor_category, COUNT(*) AS vendors
FROM (
    SELECT LOWER(TRIM(vendor_category)) AS vendor_category
    FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS
)
GROUP BY 1
ORDER BY 1;
```

**Result:** `drinks` 80, `food` 88, `merch` 32, `services` 24 (224 total).

[↩ Back to Problems table](#1-problems-in-the-raw-data)

### Q7: Pipeline checks on the final models

#### Q7.1

**Question:** Is vendors one row per vendor per festival edition?
**Test:** Grain check. `vendor_id` should be unique, and each vendor name should appear at most once per festival.

```sql
SELECT
    COUNT(*) AS vendor_rows,
    COUNT(DISTINCT vendor_id) AS distinct_vendor_ids,
    COUNT(DISTINCT festival_id) AS distinct_festivals,
    COUNT(DISTINCT LOWER(TRIM(vendor_name))) AS distinct_vendor_names,
    COUNT(DISTINCT LOWER(TRIM(vendor_name)) || '|' || festival_id) AS distinct_name_festival_pairs
FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.VENDORS;
```

**Result:** 224 rows = 224 vendor_ids = 224 name/festival pairs; 35 vendors across 8 festivals. The grain holds.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

#### Q7.2

**Question:** Is fct_purchases one row per purchase_id?
**Test:** Grain check on the built model.

```sql
SELECT
    COUNT(*) AS fct_rows,
    COUNT(DISTINCT purchase_id) AS distinct_purchase_ids,
    COUNT_IF(purchase_id IS NULL) AS null_purchase_ids,
    COUNT(*) - COUNT(DISTINCT purchase_id) AS duplicate_rows
FROM DATAEXPERT_STUDENT.ATP524.FCT_PURCHASES;
```

**Result:** 312,232 rows = 312,232 distinct IDs; 0 NULLs; 0 duplicates.

[↩ Back to Problems table](#1-problems-in-the-raw-data)

#### Q7.3

**Question:** Does fct_purchases contain every real purchase, and nothing else?
**Test:** Row-level reconciliation against raw, in both directions.

```sql
SELECT
    (SELECT COUNT(*)
     FROM DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES AS r
     LEFT JOIN DATAEXPERT_STUDENT.ATP524.FCT_PURCHASES AS f
         ON r.purchase_id = f.purchase_id
     WHERE r.terminal_id <> 'TEST-00' AND f.purchase_id IS NULL) AS real_purchases_missing_from_fct,
    (SELECT COUNT(*)
     FROM DATAEXPERT_STUDENT.ATP524.FCT_PURCHASES AS f
     LEFT JOIN DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES AS r
         ON f.purchase_id = r.purchase_id
     WHERE r.purchase_id IS NULL) AS fct_rows_not_in_raw,
    (SELECT COUNT(*)
     FROM DATAEXPERT_STUDENT.ATP524.FCT_PURCHASES AS f
     JOIN DATAEXPERT_STUDENT.FESTIVAL_CASHLESS.PURCHASES AS r
         ON f.purchase_id = r.purchase_id
     WHERE r.terminal_id = 'TEST-00') AS test_rows_leaked_into_fct;
```

**Result:** 0 missing, 0 extra, 0 test rows leaked. The fact table equals raw minus test transactions (312,251 − 19 = 312,232).

[↩ Back to Problems table](#1-problems-in-the-raw-data)

### Final dbt build results before zip:

```bash
Finished 'build' with 1 warning for target 'dev' [19.6s]
Processed: 16 models | 103 tests
Summary: 119 total | 118 success | 1 warn
```