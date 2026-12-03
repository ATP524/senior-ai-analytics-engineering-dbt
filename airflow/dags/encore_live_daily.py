"""
Run the Encore Live dbt project once a day.

Airflow decides WHEN to run and what to do when something fails (retry, alert).
dbt decides WHAT to run and in which order: `dbt build` already knows the dependencies
between the models, so Airflow does not need one task per model.

A failed dbt test makes `dbt build` exit with an error, the task fails, and Airflow
retries it and then marks the run as failed. Bad data does not reach the marts.
"""
from datetime import datetime, timedelta

from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

# The dbt project is mounted here by docker-compose.override.yml.
PROJECT_DIR = "/usr/local/airflow/encore_live"
# The production profile lives next to the DAGs, in include/profiles.yml.
PROFILES_DIR = "/usr/local/airflow/include"


def dbt(command: str) -> str:
    """The shell command for one dbt command, run against the prod target."""
    return (
        f"cd {PROJECT_DIR} && dbt {command} "
        f"--profiles-dir {PROFILES_DIR} --target prod "
        "--target-path /tmp/dbt_target --log-path /tmp/dbt_logs"
    )


with DAG(
    dag_id="encore_live_daily",
    description="Daily dbt build of the Encore Live project",
    schedule="0 6 * * *",  # every day at 06:00
    start_date=datetime(2026, 1, 1),
    catchup=False,
    default_args={"retries": 1, "retry_delay": timedelta(minutes=1)},
    tags=["dbt"],
):
    # Install the packages listed in packages.yml (does nothing if there are none).
    dbt_deps = BashOperator(task_id="dbt_deps", bash_command=dbt("deps"))

    # How old is the newest row of each source? A stale source is reported in the log.
    dbt_source_freshness = BashOperator(task_id="dbt_source_freshness", bash_command=dbt("source freshness"))

    # Run and test every model, in dependency order. A failed test stops what comes after it.
    dbt_build = BashOperator(task_id="dbt_build", bash_command=dbt("build"))

    dbt_deps >> dbt_source_freshness >> dbt_build
