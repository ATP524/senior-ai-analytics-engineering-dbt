"""
Example: run only a part of the project.

`-s source:cashless+` selects everything that is built from the cashless source: its staging models
and all the models and tests after them. The ticketing and booking models are not touched.

Use this when one source arrives at a different time from the others, or more often.
This DAG has no schedule: trigger it by hand in the UI.
"""
from datetime import datetime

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
    dag_id="example_cashless_only",
    description="Build only what depends on the cashless source",
    schedule=None,  # no schedule: run it with the Trigger button
    start_date=datetime(2026, 1, 1),
    catchup=False,
    tags=["dbt", "example"],
):
    dbt_deps = BashOperator(task_id="dbt_deps", bash_command=dbt("deps"))

    # The same selector works in your terminal: dbt ls -s source:cashless+
    dbt_build_cashless = BashOperator(
        task_id="dbt_build_cashless",
        bash_command=dbt("build -s source:cashless+"),
    )

    dbt_deps >> dbt_build_cashless
