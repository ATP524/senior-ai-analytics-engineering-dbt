# Snowflake semantic view (extra material)

This folder is the Snowflake semantic view from the Class 4 demo. It is **not part of any homework**
and it is **not built by `dbt build`**: the files sit outside the `models/` folder on purpose.

A semantic view is Snowflake's own way to store metric definitions, inside the database. It is the
same idea as our MetricFlow metrics. Tools that talk to Snowflake directly (for example Cortex
Analyst) can use it.

| | MetricFlow | Snowflake semantic view |
|---|---|---|
| Where the definition lives | dbt YAML | An object in Snowflake, created by dbt |
| How you query it | `mf query` | SQL: `semantic_view(...)` |
| Works on | Any warehouse | Snowflake only |

## Try it

1. Copy the two files into the project. Run this from the project folder:

   ```bash
   cp extras/semantic-view/packages.yml .
   cp extras/semantic-view/sv_ticket_sales.sql models/marts/
   ```

   `packages.yml` adds a dbt package from Snowflake Labs. The package brings a new materialization,
   `semantic_view`.

2. Install the package and build the model:

   ```bash
   dbt deps
   dbt build -s sv_ticket_sales
   ```

   dbt prints a warning that starts with `extraneous input 'TABLES'`. It is expected: the body of
   this model is Snowflake's semantic view syntax, not a `select`. The model still builds.

3. Query it:

   ```bash
   dbt show --inline "select * from semantic_view({{ ref('sv_ticket_sales') }} metrics ticket_revenue, tickets_sold dimensions festival_edition) order by festival_edition"
   ```

   You get one row per festival edition. Tidal Bloom 2026 has a ticket revenue of 1,368,894.70 and
   5,606 tickets sold: the same numbers as

   ```bash
   mf query --metrics ticket_revenue,tickets_sold --group-by festival__festival_edition
   ```

## Put it back

If you do not want the model in your project (for example before you zip a homework), remove the
copies:

```bash
rm packages.yml package-lock.yml models/marts/sv_ticket_sales.sql
```

`dbt deps` created `package-lock.yml`. It is safe to delete.

## Read more

- Snowflake semantic views: https://docs.snowflake.com/en/user-guide/views-semantic/overview
- The dbt package: https://github.com/Snowflake-Labs/dbt_semantic_view
