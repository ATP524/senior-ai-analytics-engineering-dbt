---
name: querying-metrics-with-metricflow
description: Answer business questions (revenue, attendance, averages, trends, "how many", "which festival") by querying the metrics defined in this dbt project with the local MetricFlow CLI (`mf`). Use whenever the user asks a question that a defined metric could answer, or asks to list, validate or query metrics.
---

# Querying metrics with MetricFlow (local, no dbt platform account)

This project runs dbt locally. The dbt MCP server's Semantic Layer tools (`list_metrics`,
`query_metrics`) need a dbt platform account, so they are NOT available here. Use the `mf`
command line tool in the shell instead.

## Rule

If a defined metric can answer the question, query the metric. Do not write your own SQL
against the tables: the metric definition is the agreed business logic, and hand-written SQL
can silently disagree with it.

## Steps

1. Refresh the semantic manifest after any YAML change. `mf` reads `target/semantic_manifest.json`.

   ```
   dbt parse
   ```

2. See which metrics exist, and which dimensions each one can be grouped by.

   ```
   mf list metrics
   mf list dimensions --metrics <metric_name>
   ```

3. Query. Dimension names use a double underscore: `<entity>__<dimension>`.
   Time uses `metric_time`, with an optional grain: `metric_time__day`, `__week`, `__month`, `__year`.

   ```
   mf query --metrics <metric_a>,<metric_b> --group-by metric_time__month --order metric_time__month
   mf query --metrics <metric> --group-by <entity>__<dimension> --where "{{ Dimension('<entity>__<dimension>') }} = 'value'" --limit 20
   ```

4. Show the user the exact `mf query` command you ran, then the result, then a one or two
   sentence answer. Add `--explain` to the same command when the user wants to see the SQL.

## When no metric fits

Say so plainly. Name the closest metric and what is missing (a dimension, a filter, a new
metric). Offer to add the metric to the YAML, then check it with:

```
dbt parse
mf validate-configs
```

Only fall back to hand-written SQL (`dbt show --inline "..."`) if the user agrees, and label
the answer as not coming from a governed metric.

## Notes

- `mf` prints Python warnings from the Snowflake connector before the result. They are harmless. Ignore them.
- If `mf` says a metric does not exist, run `dbt parse` again and check that the model has been built.
- The tables must exist in the warehouse: run `dbt build` first if a query fails with "object does not exist".
