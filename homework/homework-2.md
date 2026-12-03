# Homework 2: a macro, an incremental model and metrics

Expected time: 2 to 4 hours.

In Classes 3 and 4 we wrote a macro, made `fct_purchases` incremental and defined metrics for the
**ticketing** side. In this homework you use the same three ideas on your own:

1. a macro of your own,
2. a second incremental model,
3. metrics for the **cashless** side, queried with MetricFlow.

## Before you start

1. Start from the tag `class-4-end`, on a branch of your own. The project at this tag has everything
   this homework needs, so you can do it even if your Homework 1 was not finished.

   ```bash
   git fetch --tags
   git switch -c homework-2 class-4-end
   ```

   Do not push anything to the course repository. Work in your fork or on a local branch.

2. Check that the project builds before you change anything:

   ```bash
   dbt build
   ```

   You should see 109 nodes: 107 succeed and 2 warn. The two warnings are expected (duplicate orders
   in the raw table, and purchases that point to missing vendors). dbt also prints one more warning,
   "Skipping semantic manifest validation". It is expected too: that check only runs on the dbt
   platform.

3. Check that MetricFlow works. The setup is in [SETUP.md, section "MetricFlow"](../SETUP.md#metricflow-class-4-and-homework-2).

   ```bash
   mf list metrics
   ```

   You should see 5 metrics.

## What you have to do

### 1. A macro

Several staging models clean text in the same way, for example `lower(trim(vendor_category))`.

Create `macros/clean_text.sql` with a macro named `clean_text` that takes a column name and returns
the column in lower case with the spaces around it removed.

Use it in `stg_cashless__vendors` (for `vendor_category`) and in `stg_cashless__purchases` (for
`payment_status`). You may use it in other staging models too.

Check your work: run `dbt build`. The numbers of the project must not change. Look at the compiled
SQL of one model in `target/compiled/` to see what your macro produced.

### 2. An incremental model

`fct_check_ins` is rebuilt from zero on every run. Make it incremental.

- `materialized='incremental'`, with a `unique_key`.
- Inside `{% if is_incremental() %}`, only read the gate entries that are newer than the newest
  `checked_in_at` already in the table, minus a safety window of 1 day.
- Use `fct_purchases` as your example. It was made incremental in Class 3.

Then:

1. Run `dbt build -s fct_check_ins --full-refresh` once.
2. Run `dbt build -s fct_check_ins` a second time.
3. Count the rows in `fct_check_ins` after each run. You will write both numbers in `ANSWERS.md`.

### 3. A semantic model and three metrics

Each model has its own YAML file, and the semantic model is written inside it.

1. In `models/marts/dim_vendors.yml`, make `dim_vendors` a semantic model. `vendor_id` is its primary entity, named `vendor`.
   `vendor_category` is a dimension.
2. In `models/marts/fct_purchases.yml`, make `fct_purchases` a semantic model.
   - Its time dimension is `purchased_at`.
   - `purchase_id` is its primary entity, named `purchase`.
   - `vendor_id` and `festival_id` are foreign entities. Give them the same entity names that
     `dim_vendors` and `dim_festivals` use, so that MetricFlow can join the tables.
   - `payment_status` is a dimension.
3. Define three metrics:

   | Metric | Meaning | Where |
   |---|---|---|
   | `cashless_revenue` | Sum of `amount`, completed purchases only | `models/marts/fct_purchases.yml` |
   | `purchase_count` | Number of completed purchases | `models/marts/fct_purchases.yml` |
   | `average_purchase_value` | `cashless_revenue` divided by `purchase_count` (a ratio metric) | `models/marts/_metrics.yml` |

   A metric that is built from other metrics goes in `_metrics.yml`, like `average_order_value`.

Use the ticketing side as your example: `models/marts/fct_ticket_orders.yml` and
`models/marts/_metrics.yml`. Give every metric a `description`.

Check your work:

```bash
dbt parse
mf validate-configs
mf list metrics
```

`mf validate-configs` must finish with no errors, and `mf list metrics` must show your three metrics.

### 4. Answer two questions with your metrics

Answer each question with **one `mf query` command**. Do not write SQL.

1. At Tidal Bloom 2026, which vendor category made the most cashless revenue, and how many purchases
   did it have?
2. At Neon Pines 2026, what was the cashless revenue and the average purchase value on each of the
   three days? One of the days is different from the other two. Which one, and in which metric?

You will paste the two commands and their output in `ANSWERS.md`.

### 5. Build, then answer

Run the whole project:

```bash
dbt build
```

It must finish with no errors. Then create a file named `ANSWERS.md` in the root of the project, copy
the template from the end of this page into it, and fill it in.

## Things that often go wrong

- **`mf` does not see your change.** `mf` reads a file that dbt writes. After every change to the
  YAML, run `dbt parse` before you run `mf` again.
- **`mf` says a table does not exist.** The models must be built in your schema. Run `dbt build`.
- **A dimension is not found.** Dimension names are `entity__dimension`, with two underscores, for
  example `vendor__vendor_category`. See what is available with
  `mf list dimensions --metrics cashless_revenue`.
- **The filter in a query.** This is the form:

  ```bash
  mf query --metrics cashless_revenue --group-by vendor__vendor_category --where "{{ Dimension('festival__festival_edition') }} = 'Tidal Bloom 2026'"
  ```

- **Large numbers look strange.** `mf` can print a large number as `5.68e+06`. That is 5,680,000.
- **`mf` prints many warnings before the result.** They come from a Python library and are harmless.
- **You may use AI assistants.** You own what you submit: read it, run it, and check the numbers.

## What to submit

Upload **one zip file** on the bootcamp platform, with **exactly these 9 files**, keeping the folders:

```
ANSWERS.md
macros/clean_text.sql
models/staging/cashless/stg_cashless__vendors.sql
models/staging/cashless/stg_cashless__purchases.sql
models/marts/fct_check_ins.sql
models/marts/dim_vendors.yml
models/marts/fct_purchases.yml
models/marts/_metrics.yml
target/run_results.json
```

Do **not** zip the whole project folder. A zip with `target/`, `dbt_packages/` or `.git/` inside is
too large for the reviewer and will not be reviewed.

### About `target/run_results.json`

This file is the evidence that you ran the project. dbt rewrites it on **every** command, including
`dbt show`, `dbt parse` and `dbt compile`. So:

1. Run `dbt build` (the whole project, no `-s`).
2. Create the zip immediately after, before running any other dbt command. `mf` commands do not
   change the file.

Check the size of the file: after a full `dbt build` it is larger than 50 KB. If it is smaller than
1 KB, another command has overwritten it. Run `dbt build` again.

### Creating the zip

Run this from the root of the project.

macOS and Linux:

```bash
zip homework-2.zip ANSWERS.md macros/clean_text.sql models/staging/cashless/stg_cashless__vendors.sql models/staging/cashless/stg_cashless__purchases.sql models/marts/fct_check_ins.sql models/marts/dim_vendors.yml models/marts/fct_purchases.yml models/marts/_metrics.yml target/run_results.json
```

Windows (PowerShell, Windows 10 or later):

```powershell
tar -a -c -f homework-2.zip ANSWERS.md macros/clean_text.sql models/staging/cashless/stg_cashless__vendors.sql models/staging/cashless/stg_cashless__purchases.sql models/marts/fct_check_ins.sql models/marts/dim_vendors.yml models/marts/fct_purchases.yml models/marts/_metrics.yml target/run_results.json
```

If a command says a file does not exist, the file name or folder is wrong. Fix it; do not skip it.

## Optional extra (not reviewed)

Define a fourth metric, `spend_per_attendee`: `cashless_revenue` divided by `attendance`. The two
metrics come from two different fact tables, and MetricFlow joins them for you. Query it by festival
edition. Which edition has the lowest spend per attendee, and can you explain why with what you know
about that festival?

## ANSWERS.md template

Copy everything inside the block below into `ANSWERS.md` and fill it in. Short answers are fine:
one to three sentences each. Write in English.

````markdown
# Homework 2: answers

## 1. The macro

- The line in `stg_cashless__vendors` that calls the macro:
- What that line becomes in the compiled SQL (copy it from `target/compiled/`):

## 2. The incremental model

- Rows in `fct_check_ins` after the full refresh:
- Rows in `fct_check_ins` after the second run:
- What did the second run do? Which rows did it read, and why did the number of rows not change:
- `fct_purchases` filters on `synced_at`, not on `purchased_at`. Why:
- What would happen to `fct_purchases` if we removed `unique_key` and ran it twice:

## 3. Metrics

Question 1. Command:

```
(paste your mf query command)
```

Output:

```
(paste the output)
```

Answer in one sentence:

Question 2. Command:

```
(paste your mf query command)
```

Output:

```
(paste the output)
```

Answer in one sentence:

## 4. Why metrics

- You could answer question 1 with a SQL query on `fct_purchases`. Name one thing that can go wrong
  when ten people each write that query, and that cannot go wrong when they all use the metric:
````
