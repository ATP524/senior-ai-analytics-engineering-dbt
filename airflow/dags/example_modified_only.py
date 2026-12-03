"""
Example: build only the models that changed.

Every dbt run writes a file, `manifest.json`, that describes the whole project. The selector
`state:modified+` compares the project of today with an older manifest and selects the models
that changed, plus everything after them. It is the selector used in CI: build and test only what
a pull request changed.

dbt does not remember the previous run by itself. You have to keep the old manifest and pass its
folder with `--state`. That is what the last task does. Without `--state` dbt stops with an error.

    first run                 no saved state yet: build everything
    next run, no change       dbt has nothing to build
    after you edit a model    that model and the models after it are built

A comment added to a model counts as a change.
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
STATE_DIR = "/usr/local/airflow/include/dbt_state/modified"


def dbt(command: str) -> str:
    """The shell command for one dbt command, run against the prod target."""
    return (
        f"cd {PROJECT_DIR} && dbt {command} "
        f"--profiles-dir {PROFILES_DIR} --target prod "
        "--target-path /tmp/dbt_target --log-path /tmp/dbt_logs"
    )


with DAG(
    dag_id="example_modified_only",
    description="Build only the models that changed since the last successful run",
    schedule=None,  # no schedule: run it with the Trigger button
    start_date=datetime(2026, 1, 1),
    catchup=False,
    tags=["dbt", "example", "state"],
):
    dbt_deps = BashOperator(task_id="dbt_deps", bash_command=dbt("deps"))

    # If there is a saved manifest.json, build only what changed since then. If not, build everything.
    dbt_build_modified = BashOperator(
        task_id="dbt_build_modified",
        bash_command=(
            f"if [ -f {STATE_DIR}/manifest.json ]; then "
            + dbt(f"build -s state:modified+ --state {STATE_DIR}")
            + "; else echo 'No saved state yet: building everything.' && "
            + dbt("build")
            + "; fi"
        ),
    )

    # Keep this run's manifest for the next run. Only reached when the build succeeded.
    save_state = BashOperator(
        task_id="save_state",
        bash_command=f"mkdir -p {STATE_DIR} && cp /tmp/dbt_target/manifest.json {STATE_DIR}/",
    )

    dbt_deps >> dbt_build_modified >> save_state
