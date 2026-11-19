# Commands by class

Every command we use in the module, under the class where it first appears. Run them from the
project folder. A longer, general list: https://www.datagym.io/resources/dbt-cheatsheet

## Class 1

| Command | What it does |
|---|---|
| `dbt debug` | Checks the installation, the profile and the connection to Snowflake |
| `dbt run` | Builds every model (creates the views and tables in your schema) |
| `dbt run -s stg_ticketing__festivals` | Builds one model. `-s` is short for `--select` |
| `dbt run -s +ticket_revenue_by_festival` | Builds a model and everything it depends on (`+` before the name) |
| `dbt run -s stg_ticketing__ticket_orders+` | Builds a model and everything that depends on it (`+` after the name) |
| `dbt show -s stg_ticketing__festivals` | Prints the first rows of a model. Builds nothing |
| `dbt show --inline "select count(*) from {{ ref('stg_ticketing__festivals') }}"` | Runs a query you type and prints the result. `ref()` and `source()` work inside it |
| `dbt ls -s +ticket_revenue_by_festival` | Lists what a selection contains, without running it |
| `dbt build` | Runs models and tests together, in the right order. The command we use most |

In a model file:

| You write | What it becomes |
|---|---|
| `{{ source('ticketing', 'festivals') }}` | The raw table, declared in a `_sources.yml` file |
| `{{ ref('stg_ticketing__festivals') }}` | Another model, in your own schema. This is how dbt knows the order |

After any command, the SQL that dbt really sent to Snowflake is in `target/compiled/` (the `select`)
and `target/run/` (the `create` statement).

## Class 2

| Command | What it does |
|---|---|
| `dbt test` | Runs every test, builds no model |
| `dbt test -s fct_ticket_orders` | Runs the tests of one model |
| `dbt build -s fct_ticket_orders` | Builds one model, then runs its tests |
| `dbt build -s models/staging/ticketing` | Builds and tests every model of one folder |
| `dbt docs generate` | Writes the documentation site from your descriptions |
| `dbt docs serve` | Opens the documentation site in your browser. Stop it with Ctrl+C |

When a test fails in `dbt build`, the models that depend on the tested model are **skipped**. Fix the
problem, or the test, and build again.

Test arguments are nested under `arguments:`:

```yaml
data_tests:
  - unique
  - not_null
  - accepted_values:
      arguments:
        values: ['completed', 'refunded', 'cancelled']
  - relationships:
      arguments:
        to: ref('dim_festivals')
        field: festival_id
```

## Class 3

| Command | What it does |
|---|---|
| `dbt compile -s stg_cashless__purchases` | Writes the compiled SQL of a model to `target/compiled/`, without running it. Use it to see what a macro became |
| `dbt run -s fct_purchases` | On an incremental model: adds or updates only the new rows |
| `dbt run -s fct_purchases --full-refresh` | Drops the incremental model and builds it again from zero |
| `dbt build --full-refresh` | The same, for the whole project |
| `dbt build -s daily_cashless_spend` | Runs the unit tests of the model first, then builds it, then runs its data tests |
| `dbt source freshness` | Says how long ago the newest row of each source arrived |
| `dbt build --target prod` | Runs against another target of your profile (another schema) |
| `dbt ls -s state:modified+ --state path/to/artifacts` | Lists the models you changed, and what depends on them, compared with an earlier run |

In an incremental model:

| You write | What it means |
|---|---|
| `{{ config(materialized='incremental', unique_key='purchase_id') }}` | Build incrementally; a row with a key that already exists is updated, not inserted again |
| `{% if is_incremental() %} ... {% endif %}` | This part is only used when the table already exists and there is no `--full-refresh` |
| `{{ this }}` | The table of this model, as it is now in Snowflake |
| `{{ cents_to_dollars('amount_cents') }}` | A call to a macro from the `macros/` folder |

## Class 4

The setup of `mf` is in [SETUP.md, section "MetricFlow"](SETUP.md#metricflow-class-4-and-homework-2).

| Command | What it does |
|---|---|
| `dbt parse` | Reads the project again. Run it after you change a semantic model or a metric, before `mf` |
| `mf validate-configs` | Checks the semantic models and the metrics |
| `mf list metrics` | Lists the metrics and the dimensions each one can be grouped by |
| `mf list dimensions --metrics ticket_revenue` | Lists the dimensions of one metric |
| `mf query --metrics ticket_revenue` | The value of a metric |
| `mf query --metrics ticket_revenue,tickets_sold --group-by festival__festival_edition` | Several metrics, by a dimension. The form is `entity__dimension` |
| `mf query --metrics ticket_revenue --group-by metric_time__month` | A metric over time: `day`, `week`, `month`, `quarter` or `year` |
| `mf query --metrics ticket_revenue --group-by customer__country --order -ticket_revenue --limit 5` | Sorted, highest first (`-`), top 5 |
| `mf query --metrics ticket_revenue --explain` | Shows the SQL that MetricFlow wrote, without the result |

## Git, in every class

| Command | What it does |
|---|---|
| `git switch -c my-class-2 class-1-end` | Starts a branch of your own from a checkpoint |
| `git add -A` then `git commit -m "message"` | Saves your work on your branch |
| `git diff class-2-end` | Compares your work with a checkpoint |

More in [CHECKPOINTS.md](CHECKPOINTS.md#how-to-use-a-tag).
