# Airflow example (extra material)

This folder is the Airflow project from the Class 3 demo. It is **not part of any homework**. Use it
if you want to see how a dbt project is scheduled.

The main DAG is `encore_live_daily`, with three tasks:

```
dbt_deps  >>  dbt_source_freshness  >>  dbt_build
```

Airflow decides **when** to run and what to do on failure. dbt decides **what** to run and in which
order. That is why there is one `dbt build` task and not one task per model.

There are four more small DAGs to read and try: see "More example DAGs" below.

## What you need

- Docker Desktop, running.
- The Astro CLI: https://www.astronomer.io/docs/astro/cli/install-cli

## Run it

1. In a terminal, set these variables. They are read by `docker-compose.override.yml` and passed to
   the container, so that no password or key is written in a file.

   ```bash
   export SNOWFLAKE_ACCOUNT=<snowflake_account>
   export SNOWFLAKE_USER=<your_snowflake_user>
   export SNOWFLAKE_ROLE=<role>
   export SNOWFLAKE_WAREHOUSE=<warehouse>
   export SNOWFLAKE_DATABASE=<database>
   export PRIVATE_KEY_PATH=</full/path/to/rsa_key.p8>
   export PRIVATE_KEY_PASSPHRASE='<your_passphrase>'
   export DBT_PROD_SCHEMA=<your_snowflake_user>_PROD
   ```

   `DBT_PROD_SCHEMA` is the schema the scheduled run builds into. It is a different schema from the
   one you develop in: that is the difference between a dev target and a prod target.

   If your passphrase has only digits, this setup does not work (dbt reads it as a number when it
   comes from an environment variable). Generate a key pair with a passphrase that contains letters.

2. In the same terminal, from this folder:

   ```bash
   astro dev start
   ```

   The first start builds the image and takes a few minutes. The Airflow UI opens at
   http://localhost:8081.

3. In the UI, switch the DAG `encore_live_daily` on and press **Trigger**. Open the run and read the
   log of each task: it is the same dbt output you see in your terminal.

4. When you are done:

   ```bash
   astro dev stop
   ```

## What is in the folder

| File | What it is |
|---|---|
| `dags/encore_live_daily.py` | The main DAG. Three `BashOperator` tasks that call dbt |
| `dags/example_*.py` | Four more example DAGs, see below |
| `Dockerfile` | The Airflow image, plus one line that installs dbt v2 |
| `docker-compose.override.yml` | Mounts the dbt project and your private key into the container |
| `include/profiles.yml` | The dbt profile used inside the container (target `prod`, no secrets) |
| `.astro/config.yaml` | Ports: the UI is on 8081, so it does not clash with something else on 8080 |

## More example DAGs

These four have no schedule. Switch one on and press **Trigger** to run it. Each file starts with a
comment that explains it.

| DAG | What it shows | The dbt command |
|---|---|---|
| `example_cashless_only` | Run a part of the project | `dbt build -s source:cashless+` |
| `example_pre_and_post_tasks` | A dummy task before dbt and one after it | `dbt build` |
| `example_fresh_sources_only` | Build only what depends on a source with new data | `dbt build -s source_status:fresher+ --state ...` |
| `example_modified_only` | Build only the models that changed | `dbt build -s state:modified+ --state ...` |

The last two compare this run with the previous one. dbt does not remember the previous run by
itself: each DAG copies the files of its run (`manifest.json`, `sources.json`) to
`include/dbt_state/` in its last task, and gives that folder to dbt with `--state` in the next run.
So for each of the two:

- The first run finds no saved state and builds everything.
- Trigger it again: nothing changed, and the log says "Nothing to do".
- For `example_modified_only`, add a comment to a model and trigger again: only that model and the
  ones after it are built.
- For `example_fresh_sources_only`, the build only happens again when new rows arrive in
  `cashless.purchases`. That table does not change during the module, so here you will only see the
  first two cases.

To start again from zero, delete the folder `include/dbt_state/`. It is ignored by git.

## Try this

- Break a model (remove the `qualify` line in `stg_ticketing__ticket_orders`) and trigger the DAG.
  `dbt_build` fails, Airflow retries it once, then marks the run as failed. The marts in the prod
  schema keep yesterday's good data.
- Read the log of `dbt_source_freshness`: it says the purchases source is stale. Nothing has synced
  since the last festival.

## Other ways to run dbt in Airflow

Here each task is one dbt command. The library Cosmos turns every dbt model into its own Airflow
task, which gives a nicer view and retries per model, and costs more scheduling work. We do not use
it in this module: https://astronomer.github.io/astronomer-cosmos/
