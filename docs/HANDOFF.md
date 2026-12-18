# HANDOFF — Homework 1 (dbt, Encore Live)

## 1. Current Phase
Submission complete — awaiting upload of `homework-1.zip` to the bootcamp platform.

## 2. Completed Since Last Handoff
- Created `models/marts/spend_by_vendor_category.sql` + `.yml` (user edited yml: `severity: warn` on `accepted_values`).
- Removed duplicate `amount` column block in `models/staging/cashless/stg_cashless__purchases.yml` (stale `/10.0` copy; dbt 1.13 compile error).
- User updated `ANSWERS.md` (Section 5 answers + final build results block) and ran full `dbt build` (dbt 2.0.20): 119 total, 16 models, 102 pass, 1 warn, 0 errors.
- Built `senior-ai-analytics-engineering-dbt/homework-1.zip` after explicit user approval: exactly the 14 required files, bytes match disk, `target/run_results.json` is the 19:24:43 build.

## 3. Key Decisions & Schema Quirks
- `spend_by_vendor_category`: grain = festival edition (`festival_name`, `edition_year`) x `vendor_category`; built on `fct_purchases`, `dim_vendors`, `dim_festivals` only (no staging).
- Spend = `payment_status = 'completed'` only (filter before aggregating, so `purchases = count(*)` excludes refunds); `total_spend = sum(amount)` (already dollars).
- Tidal Bloom 2026: merch = 6,713 purchases / $345,905 completed-only ($354,265 if refunded included, per ANSWERS note). Lowest edition: Neon Pines 2026, $428,936.
- `fct_purchases` already excludes test terminals ($0 / `TEST*`) and sign-corrected negative amounts; `customer_id` nulls kept on purpose.

## 4. Known Issues / Blockers
- Pre-existing warning (non-blocking): `source_unique_ticketing_ticket_orders_order_id` — 82 duplicate order_id rows in raw source (`models/staging/ticketing/_sources.yml`).
- Environment quirk: shell `SNOWFLAKE_PRIVATE_KEY_PATH` can point to missing `~/.ssh/rsa_key.p8`; real key is `~/.ssh/snowflake_rsa_key.p8` (set in `~/.zshrc`). Prefix dbt commands with `SNOWFLAKE_PRIVATE_KEY_PATH=/Users/atp/.ssh/snowflake_rsa_key.p8` if it fails.
- Standing user rule: never create/overwrite the submission zip without review + explicit approval.

## 5. Exact Next Step
Upload `senior-ai-analytics-engineering-dbt/homework-1.zip` to the bootcamp platform (no further dbt commands before upload; any dbt command would overwrite `run_results.json`).
