"""
Example: build only the models whose source has new data.

`dbt source freshness` writes a file, `sources.json`, with the time of the newest row of each
source. The selector `source_status:fresher+` compares that file with the one from the previous
run and selects the sources that received new rows, plus everything after them.

dbt does not remember the previous run by itself. You have to keep the old file and pass its
folder with `--state`. That is what the last task does. Without `--state` the selector selects
nothing and gives no error.

Only sources with a freshness setting can be compared. In this project that is
`cashless.purchases`.

    first run            no saved state yet: build everything
    next run             nothing new arrived: dbt has nothing to build
    after a new load     stg_cashless__purchases and the models after it are built

This DAG has no schedule: trigger it by hand in the UI.
"""
from datetime import datetime

from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

# The dbt project is mounted here by docker-compose.override.yml.
PROJECT_DIR = "/usr/local/airflow/encore_live"
# The production profile lives next to the DAGs, in include/profiles.yml.
PROFILES_DIR = "/usr/local/airflow/include"

# Where this DAG keeps the files of its previous run. The folder include/ is shared with your
# computer, so the state survives a restart of Airflow. It is ignored by git.
STATE_DIR = "/usr/local/airflow/include/dbt_state/fresh_sources"


def dbt(command: str) -> str:
    """The shell command for one dbt command, run against the prod target."""
    return (
        f"cd {PROJECT_DIR} && dbt {command} "
        f"--profiles-dir {PROFILES_DIR} --target prod "
        "--target-path /tmp/dbt_target --log-path /tmp/dbt_logs"
    )


with DAG(
    dag_id="example_fresh_sources_only",
    description="Build only what depends on a source that received new data",
    schedule=None,  # no schedule: run it with the Trigger button
    start_date=datetime(2026, 1, 1),
    catchup=False,
    tags=["dbt", "example", "state"],
):
    dbt_deps = BashOperator(task_id="dbt_deps", bash_command=dbt("deps"))

    # Writes /tmp/dbt_target/sources.json: the newest row of each source, as of now.
    dbt_source_freshness = BashOperator(
        task_id="dbt_source_freshness",
        bash_command=dbt("source freshness"),
    )

    # If there is a saved sources.json, build only what is fresher than it. If not, build everything.
    dbt_build_fresh = BashOperator(
        task_id="dbt_build_fresh",
        bash_command=(
            f"if [ -f {STATE_DIR}/sources.json ]; then "
            + dbt(f"build -s source_status:fresher+ --state {STATE_DIR}")
            + "; else echo 'No saved state yet: building everything.' && "
            + dbt("build")
            + "; fi"
        ),
    )

    # Keep this run's files for the next run. Only reached when the build succeeded.
    save_state = BashOperator(
        task_id="save_state",
        bash_command=(
            f"mkdir -p {STATE_DIR} && "
            f"cp /tmp/dbt_target/sources.json /tmp/dbt_target/manifest.json {STATE_DIR}/"
        ),
    )

    dbt_deps >> dbt_source_freshness >> dbt_build_fresh >> save_state
