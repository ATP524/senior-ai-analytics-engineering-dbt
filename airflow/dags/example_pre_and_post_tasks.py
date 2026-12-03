"""
Example: tasks before and after dbt.

A real pipeline is rarely only dbt. Something loads the raw data first, and something uses the
result afterwards. Here both are dummy tasks that only print a line, to show the form:

    wait_for_raw_data  >>  dbt_build  >>  notify_team

In a real DAG the first task could be a sensor that waits for a file or for the loading tool, and
the last one could send a message or refresh a dashboard. If `dbt_build` fails, `notify_team` does
not run.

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
    dag_id="example_pre_and_post_tasks",
    description="A dummy task before dbt and a dummy task after it",
    schedule=None,  # no schedule: run it with the Trigger button
    start_date=datetime(2026, 1, 1),
    catchup=False,
    tags=["dbt", "example"],
):
    # Dummy: stands for "wait until today's raw data has landed".
    wait_for_raw_data = BashOperator(
        task_id="wait_for_raw_data",
        bash_command="echo 'Pretend: waiting for the raw data to land...' && sleep 5 && echo 'Raw data is here.'",
    )

    dbt_build = BashOperator(task_id="dbt_build", bash_command=dbt("build"))

    # Dummy: stands for "tell the team", "refresh the dashboard", "start the next pipeline".
    notify_team = BashOperator(
        task_id="notify_team",
        bash_command="echo 'Pretend: telling the team that the marts are ready.'",
    )

    wait_for_raw_data >> dbt_build >> notify_team
