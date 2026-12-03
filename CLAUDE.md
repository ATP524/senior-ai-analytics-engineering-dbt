# Encore Live — instructions for AI assistants

This file is read by Claude Code at the start of every session in this folder. It holds the rules
of **this** project: the things a new teammate would have to be told, because they cannot be guessed
from one file. Other assistants read a file like this one under another name (for example
`AGENTS.md`).

Keep it short. An instruction file that nobody maintains is worse than none.

## The project

- A dbt project (`encore_live`) for a company that runs music festivals. Warehouse: Snowflake.
- It runs on **dbt v2**. Syntax from older dbt tutorials is often wrong here; see "dbt v2" below.
- Three source systems: `ticketing`, `cashless`, `booking`.
- Everything is built into **one schema**, the one in the developer's profile. Do not set a custom
  `schema` or `database` in a model.

## Before you write

1. Read a model of the same kind in the same folder, and follow its form.
2. Look at the data first: `dbt show -s <model>` or `dbt show --inline "<query>" --limit 20`.
3. State the grain of the model you are about to write ("one row per ...").

## Folders and names

| Layer | Folder | Name | Built as |
|---|---|---|---|
| Staging | `models/staging/<source>/` | `stg_<source>__<table>` (two underscores) | view |
| Facts | `models/marts/` | `fct_<events>` | table, or incremental |
| Dimensions | `models/marts/` | `dim_<things>` | table |
| Answers for the business | `models/marts/` | a plain name, e.g. `ticket_revenue_by_festival` | table |

- Every model has a YAML file with the same name next to it: `fct_ticket_orders.sql` and
  `fct_ticket_orders.yml`. One model per YAML file. Do not create a shared file for several models.
- Each source folder has its own `_sources.yml`. Files that start with `_` are not about one model
  (`_sources.yml`, `_unit_tests.yml`, `_metrics.yml`).
- The materialization comes from the folder (`dbt_project.yml`). Add a `config()` block only when a
  model must be different, for example an incremental model.

## How a model is written

**Staging model:** one raw table in, one clean model out.

```sql
with source as (

    select * from {{ source('ticketing', 'ticket_types') }}

)

select
    ticket_type_id,
    festival_id,
    ticket_type_name,
    price_cents / 100.0 as price    -- raw is in cents
from source
```

- Always start with the `source` CTE that selects from `source()`. Then one final `select`.
- `source()` is used **only** in staging models, and each raw table has exactly one staging model.
- Staging renames, casts and cleans (trim, lower, cents to dollars, duplicates, test rows). It does
  not join and it does not aggregate.
- Do not remove rows without a comment on the line that says why.

**Mart:** built on other models with `ref()`.

- Start with one CTE per input, named after what it holds: `orders as (select * from {{ ref(...) }})`.
- First line of the file: a comment with the grain, `-- Grain: one row per ticket order.`
- Never use `source()` or a raw table name in a mart.
- Qualify every column with its CTE name when there is a join.

**SQL style:** lower case keywords, four spaces, one column per line, trailing commas, no
`select *` in the final select. A short comment where a line holds a business rule.

## Business rules that are easy to get wrong

- **Money** is stored in cents in the raw tables and in dollars everywhere else. Convert once, in
  staging. If `macros/cents_to_dollars.sql` exists, use the macro.
- **"Revenue" and "spend" count completed rows only** (`order_status = 'completed'`,
  `payment_status = 'completed'`), unless the request says otherwise. Say which rule you used.
- **`customer_id` can be empty in purchases** (a wristband that was never registered). These rows
  are real. Do not filter them out and do not add a `not_null` test on that column.
- **Late data:** a purchase can arrive days after it happened. Incremental filters use `synced_at`
  (arrival), not `purchased_at` (event), with a lookback window and a `unique_key`.
- If a metric exists for the question (`mf list metrics`), answer with `mf query`. Do not write your
  own SQL for a number that is already defined.

## Tests and descriptions

Every new model gets its own YAML file (`<model_name>.yml`, next to the `.sql`), in the same change,
with:

- a description that states the grain;
- a description for the key columns and for any column whose meaning is not obvious;
- `unique` and `not_null` on the primary key;
- `accepted_values` on columns with a fixed list, `relationships` on foreign keys.

## dbt v2

- Tests are declared under `data_tests:`, and their arguments are nested under `arguments:`:

  ```yaml
  data_tests:
    - accepted_values:
        arguments:
          values: ['completed', 'refunded']
    - relationships:
        arguments:
          to: ref('dim_festivals')
          field: festival_id
  ```

- Do not install packages or change `dbt_project.yml` unless asked.

## How to check your work

- Build what you changed and what depends on it: `dbt build -s <model>+`. Never stop at `dbt run`.
- Show the result: `dbt show -s <model>`. Compare the row count with the input and explain a
  difference.
- A warning that was there before your change is fine. A new one needs an explanation.
- Report what you ran and what it returned. If something was not run, say so.

## Do not

- Do not edit `profiles.yml`, and never print or commit a key, a passphrase or an account name.
- Do not commit, push, or change git tags unless asked.
- Do not fix a failing test by deleting it or loosening it without saying so. A failing test is
  information.
- Do not invent a table, a column or a number. If you have not seen it in the data, look.
