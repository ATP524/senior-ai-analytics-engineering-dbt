## 2. Problems found in the raw data

List each problem you found in the raw `vendors` and `purchases` tables and what you did about it.

| Table | Column | Problem | What I did, and in which model | Evidence |
|---|---|---|---|---|
| purchases | vendor_id | 309 rows (9 IDs, 99001–99009) reference vendor_ids that do not exist in `vendors`. Checked hypotheses: not test data (none on TEST-00), not vendors missing from `vendors` (each 99xxx ID is scattered across ~1 terminal per sale and dozens of real vendors), and not shared terminals (no real terminal is ever used by two vendors). For all 309 rows, the number extracted from `terminal_id` (the `###` in `T###-##`) exists as a `vendor_id` in `vendors`, and that vendor's `festival_id` matches the purchase's `festival_id`, so the `vendor_id` itself was corrupted. | `stg_cashless__purchases`: joined to the vendors source and repaired `vendor_id` with the vendor number parsed from `terminal_id` when the raw value has no match (`COALESCE`). Kept the original as `vendor_id_raw` and added an `is_vendor_id_repaired` flag. Tested with `not_null` + `relationships` to `stg_cashless__vendors`, and `assert_purchases_festival_matches_vendor`. | [Q1.1](#q11) · [Q1.2](#q12) · [Q1.3](#q13) · [Q1.4](#q14) · [Q1.5](#q15) · [Q1.6](#q16) · [Q1.7](#q17) |
| purchases | terminal_id | 19 rows come from a test terminal (`TEST-00`), spread across 19 different vendors and all $0. It is the only value that does not follow the T###-## format. | `stg_cashless__purchases`: added an `is_test_terminal` flag using the `is_test_terminal` macro (matches any terminal starting with TEST, so future test accounts are also caught). `fct_purchases`: excluded test-terminal rows. Tests: `assert_purchases_terminal_id_format` (all non-test terminals are T###-##) and `warn_new_test_terminals` (warns if a test terminal other than TEST-00 appears). | [Q2.1](#q21) · [Q2.2](#q22) · [Q2.3](#q23) |
| purchases | amount_cents | 19 rows have a $0 amount, all on the test terminal. | Removed from `fct_purchases` by the test-terminal exclusion. `assert_zero_amount_only_on_test_terminal` (on staging) confirms $0 amounts only come from test terminals. | [Q3.1](#q31) |
| purchases | amount_cents | 28 rows have negative amounts (27 `completed`, 1 `refunded`). Not refunds (7,945 real refunds are stored as positive), not one faulty device (28 terminals, 26 vendors, 8 festivals), and only 2 of 28 match an earlier positive purchase. Their size matches normal purchases ($6–$70, median $12), so the sign is most likely wrong. | `stg_cashless__purchases`: converted to dollars as `amount = ABS(amount_cents) / 100.0` and added an `is_amount_sign_corrected` flag. `assert_purchases_have_positive_amount` passes on `fct_purchases`. | [Q3.1](#q31) · [Q4.1](#q41) · [Q4.2](#q42) · [Q4.3](#q43) |
| purchases | payment_status | Inconsistent capitalization: `completed`, `Completed`, `refunded`. | `stg_cashless__purchases`: standardized with `LOWER(TRIM(payment_status))`. Tested with `accepted_values` ['completed', 'refunded']. | [Q5.1](#q51) |
| purchases | customer_id | 6,212 rows have a NULL customer_id. | Kept as-is in `stg_cashless__purchases` and `fct_purchases` (likely purchases not linked to a customer account). No value imputed; the rows remain valid sales. | [Q5.1](#q51) |
| vendors | vendor_category | 11 variants of 4 categories due to case and trailing whitespace (e.g. `Food`, `food`, `FOOD `). | `stg_cashless__vendors`: standardized with `LOWER(TRIM(vendor_category))`, giving `food`, `drinks`, `merch`, `services`. Tested with `not_null` (+ `accepted_values` at warn severity). | [Q6.1](#q61) · [Q6.2](#q62) |

Pipeline checks on the final models (not raw-data problems): [Q7.1](#q71) · [Q7.2](#q72) · [Q7.3](#q73)

---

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

#### Q1.4

**Hypothesis:** The 99xxx IDs are real vendors missing from the vendors table.
**Prediction if true:** each 99xxx ID would use a small, consistent set of terminals. **If corrupted:** each would be scattered across many unrelated vendors' terminals.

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

**Result:** About one new terminal per sale (e.g. 99001: 27 purchases on 27 terminals belonging to 26 vendors; 99008: 43 purchases on 43 terminals belonging to 40 vendors). **Rejected:** this does not look like a real vendor.

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

#### Q4.3

**Question:** Does the fix make every fact-table amount positive?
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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)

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

[↩ Back to Problems table](#2-problems-found-in-the-raw-data)