# Homework 1: build and test the cashless side

Expected time: 2 to 4 hours.

In Classes 1 and 2 we built the **ticketing** side of Encore Live together: staging models, facts and
dimensions, tests and descriptions. In this homework you do the same work, on your own, for the
**cashless** side: the vendors on site and the purchases people make with their wristbands.

Nobody has cleaned this data for you. Finding what is wrong with it is part of the homework.

## Before you start

1. Start from the tag `class-2-end`, on a branch of your own:

   ```bash
   git fetch --tags
   git switch -c homework-1 class-2-end
   ```

   Do not push anything to the course repository. Work in your fork or on a local branch.

2. Check that the project builds before you change anything:

   ```bash
   dbt build
   ```

   You should see 64 nodes: 63 succeed and 1 warns. The warning is expected (duplicate orders in the raw
   table, the one we saw in class).

## The data

The two raw tables are in the Snowflake schema `FESTIVAL_CASHLESS`, in the same database as the
ticketing tables. They are **not declared as a source yet**. Declaring them is task 2.

**`vendors`**: one row per vendor per festival edition. A vendor that sells at two editions has two
rows and two different `vendor_id`s.

| Column | Meaning |
|---|---|
| `vendor_id` | Identifier of a vendor at one festival edition |
| `festival_id` | The festival edition |
| `vendor_name` | Name of the vendor |
| `vendor_category` | What the vendor sells: food, drinks, merch or services |
| `commission_rate` | Share of each sale that Encore Live keeps (0.15 means 15%) |

**`purchases`**: one row per purchase (one tap of a wristband on a vendor's payment terminal).

| Column | Meaning |
|---|---|
| `purchase_id` | Identifier of the purchase |
| `customer_id` | The customer the wristband is registered to |
| `vendor_id` | The vendor that sold |
| `festival_id` | The festival edition |
| `amount_cents` | Value of the purchase, in cents |
| `payment_status` | Status of the payment |
| `terminal_id` | The payment terminal that recorded the purchase |
| `purchased_at` | When the wristband was tapped |
| `synced_at` | When the terminal sent the purchase to the central system |

Two facts from the business that you will need:

- Attendees can use a wristband without registering it to their account. The money they spend is
  real money.
- The terminal with id `TEST-00` is used by the technical team to test the system. It is not a vendor.

## Tasks

Use exactly the file and model names given here. The reviewer looks for these names.

### 1. Look at the raw data

Before writing any model, query the two raw tables in Snowflake (`FESTIVAL_CASHLESS.VENDORS` and
`FESTIVAL_CASHLESS.PURCHASES`) and write down every problem you find. In class
we found cents, mixed-case values, duplicates and several spellings of the same value. Expect the
same kind of problems here, and a few new ones. You will list them in `ANSWERS.md`.

### 2. Declare the source and test it

Each source system has its own folder inside `models/staging/`. The folder `ticketing/` is there
from class. Create the folder `models/staging/cashless/`, and in it the file
`models/staging/cashless/_sources.yml`.

In that file, declare a source:

- The source is named `cashless`.
- Its schema is `FESTIVAL_CASHLESS`.
- It has two tables, `vendors` and `purchases`. Give each one a description.

Use `models/staging/ticketing/_sources.yml` as an example of the form.

Then add data tests to the two tables. At least: the key of each table is unique and not null.

Check your work: `dbt build` must still finish with no errors, and now it runs your new tests.

### 3. Staging models

In the same folder, create `models/staging/cashless/stg_cashless__vendors.sql` and
`models/staging/cashless/stg_cashless__purchases.sql`.

- Read from the raw tables with `source()`.
- Fix the problems you found in task 1.
- Convert money from cents to dollars. Name the column `amount`.
- Keep `purchased_at` and `synced_at` in `stg_cashless__purchases`. You will need both in Homework 2.

Each model has its own YAML file, with the same name as the model. Create
`models/staging/cashless/stg_cashless__vendors.yml` and
`models/staging/cashless/stg_cashless__purchases.yml`, each with a description and tests.
`models/staging/ticketing/stg_ticketing__ticket_orders.yml` shows the form.

### 4. Marts

Create `models/marts/dim_vendors.sql` and `models/marts/fct_purchases.sql`.

- Read from your staging models with `ref()`.
- `fct_purchases` must be a plain table (it already is one, because of the folder configuration).
  It must contain at least `purchase_id`, `customer_id`, `vendor_id`, `festival_id`,
  `payment_status`, `amount`, `purchased_at` and `synced_at`.

Create a YAML file for each one, `models/marts/dim_vendors.yml` and `models/marts/fct_purchases.yml`
(`models/marts/fct_ticket_orders.yml` shows the form), with:

- A description for each model. **The description must state the grain** ("one row per ...").
- A description for the key columns and for every column whose meaning is not obvious.
- Tests on the primary key of each model.
- `accepted_values` tests where a column has a fixed list of values.
- `relationships` tests from `fct_purchases` to `dim_vendors`, `dim_festivals` and `dim_customers`.

Two things will happen. Both are on purpose.

**One `relationships` test will fail.** Find out which rows fail and why. Then decide what to do, and
make `dbt build` finish without errors. There is more than one acceptable decision. What matters is
that you can explain it. You will write your decision in `ANSWERS.md`.

**Some purchases have no `customer_id`.** Keep these rows. Do not filter them out, and explain in the
column description why the value can be missing.

### 5. One singular test

Create `tests/assert_purchases_have_positive_amount.sql`: a query on `fct_purchases` that returns the
rows where the amount is zero or negative. The test must pass, so decide what to do with those rows
in your models.

### 6. One answer model

Create `models/marts/spend_by_vendor_category.sql`: cashless spend per festival edition and vendor
category.

- Grain: one row per festival edition per vendor category.
- Columns: `festival_name`, `edition_year`, `vendor_category`, `purchases` (how many), `total_spend`
  (in dollars).
- Only completed purchases count as spend.
- Build it on top of your marts and `dim_festivals`, not on top of staging models.

Create `models/marts/spend_by_vendor_category.yml` with a description of the model.

### 7. Build, then answer

Run the whole project:

```bash
dbt build
```

It must finish with no errors. Warnings are fine if you can explain them.

Then create a file named `ANSWERS.md` in the root of the project, copy the template from the end of
this page into it, and fill it in.

## Things that often go wrong

- **Test arguments must be nested under `arguments:`.** Older tutorials and AI assistants often write
  the old form, and dbt stops with an error. This is the correct form:

  ```yaml
  data_tests:
    - accepted_values:
        arguments:
          values: ['a', 'b']
    - relationships:
        arguments:
          to: ref('dim_festivals')
          field: festival_id
  ```

- **`dbt build` skips models.** When a test fails, dbt does not build the models that depend on the
  tested model. Fix or reconfigure the failing test first.
- **Results go to your own schema.** Query your models with `dbt show -s model_name`, or in Snowflake
  under your schema.
- **You may use AI assistants.** You own what you submit: read it, run it, and check the numbers.

## What to submit

Upload **one zip file** on the bootcamp platform, with **exactly these 14 files**, keeping the folders:

```
ANSWERS.md
models/staging/cashless/_sources.yml
models/staging/cashless/stg_cashless__vendors.sql
models/staging/cashless/stg_cashless__vendors.yml
models/staging/cashless/stg_cashless__purchases.sql
models/staging/cashless/stg_cashless__purchases.yml
models/marts/dim_vendors.sql
models/marts/dim_vendors.yml
models/marts/fct_purchases.sql
models/marts/fct_purchases.yml
models/marts/spend_by_vendor_category.sql
models/marts/spend_by_vendor_category.yml
tests/assert_purchases_have_positive_amount.sql
target/run_results.json
```

Do **not** zip the whole project folder. A zip with `target/`, `dbt_packages/` or `.git/` inside is
too large for the reviewer and will not be reviewed.

### About `target/run_results.json`

This file is the evidence that you ran the project. dbt rewrites it on **every** command, including
`dbt show`, `dbt compile` and `dbt docs generate`. So:

1. Run `dbt build` (the whole project, no `-s`).
2. Create the zip immediately after, before running any other dbt command.

Check the size of the file: after a full `dbt build` it is larger than 50 KB. If it is smaller than
1 KB, another command has overwritten it. Run `dbt build` again.

### Creating the zip

Run this from the root of the project.

macOS and Linux:

```bash
zip homework-1.zip ANSWERS.md models/staging/cashless/_sources.yml models/staging/cashless/stg_cashless__vendors.sql models/staging/cashless/stg_cashless__vendors.yml models/staging/cashless/stg_cashless__purchases.sql models/staging/cashless/stg_cashless__purchases.yml models/marts/dim_vendors.sql models/marts/dim_vendors.yml models/marts/fct_purchases.sql models/marts/fct_purchases.yml models/marts/spend_by_vendor_category.sql models/marts/spend_by_vendor_category.yml tests/assert_purchases_have_positive_amount.sql target/run_results.json
```

Windows (PowerShell, Windows 10 or later):

```powershell
tar -a -c -f homework-1.zip ANSWERS.md models/staging/cashless/_sources.yml models/staging/cashless/stg_cashless__vendors.sql models/staging/cashless/stg_cashless__vendors.yml models/staging/cashless/stg_cashless__purchases.sql models/staging/cashless/stg_cashless__purchases.yml models/marts/dim_vendors.sql models/marts/dim_vendors.yml models/marts/fct_purchases.sql models/marts/fct_purchases.yml models/marts/spend_by_vendor_category.sql models/marts/spend_by_vendor_category.yml tests/assert_purchases_have_positive_amount.sql target/run_results.json
```

If a command says a file does not exist, the file name or folder is wrong. Fix it; do not skip it.

## Optional extra (not reviewed)

Do the same for the booking side, in `models/staging/booking/` (its source is already declared
there): `stg_booking__artists`, `stg_booking__performances`, `dim_artists`,
`fct_performances`. Then answer: which performances were cancelled at Neon Pines 2026, and on which
day? Do not add these files to the zip.

## ANSWERS.md template

Copy everything inside the block below into `ANSWERS.md` and fill it in. Short answers are fine:
one to three sentences each. Write in English.

```markdown
# Homework 1: answers

## 1. Problems in the raw data

List each problem you found in the raw `vendors` and `purchases` tables and what you did about it.

| Table | Column | Problem | What I did, and in which model |
|---|---|---|---|
|  |  |  |  |

## 2. Grain and row counts

- Grain of `fct_purchases` (one row per ...):
- Number of rows in the raw `purchases` table:
- Number of rows in my `fct_purchases`:
- If the two numbers are different, why:

## 3. The failing relationships test

- Which test failed, and how many rows failed:
- What is wrong with those rows:
- What I decided to do, and why:

## 4. Purchases without a customer

- How many rows in `fct_purchases` have no `customer_id`:
- Why I kept them:
- Why there is no `not_null` test on that column:

## 5. Answers from spend_by_vendor_category

- At Tidal Bloom 2026, the vendor category with the highest spend, and the amount:
- The festival edition with the lowest total spend, and the amount:

## 6. AI assistants (optional)

- Did you use an AI assistant? For what?
- One thing it got wrong, or that you changed:
```
