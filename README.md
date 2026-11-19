# Senior AI Analytics Engineering Boot Camp: the dbt module

The dbt project we build together in the dbt module of the Senior AI Analytics Engineering Boot Camp
(weeks 4 and 5). The repository has the project at each step of the module, one git tag per step,
so you can start every class and every homework from the right place.

## Start here

1. **Set up your computer before Class 1.** Follow [SETUP.md](SETUP.md): it installs dbt, creates
   your key pair and your profile, step by step, and ends with `dbt debug` passing.
2. **Get the project** (step 3 of the setup):

   ```bash
   git clone https://github.com/DataExpert-io/senior-ai-analytics-engineering-dbt.git
   cd senior-ai-analytics-engineering-dbt
   git remote set-url --push origin no_push
   git switch -c my-class-1 class-1-start
   ```

3. **At the start of every class and every homework**, run the command of that class from the table
   below.

## The command for each class

| When | Run this |
|---|---|
| Class 1 | `git switch -c my-class-1 class-1-start` (you ran it in step 2) |
| Class 2 | `git switch -c my-class-2 class-1-end` |
| Homework 1 | `git switch -c homework-1 class-2-end` |
| Class 3 | `git switch -c my-class-3 class-3-start` |
| Class 4 | `git switch -c my-class-4 class-3-end` |
| Homework 2 | `git switch -c homework-2 class-4-end` |

**Before you switch**, commit your work: `git add -A`, then `git commit -m "My work from class 1"`.
**After you switch**, run `dbt build`, so the tables in your schema match the code you now have.

## Do not push

You may have write access to this repository. Please do not push to it: the third command of step 2
switches push off on your clone. Homework is submitted as a zip on the bootcamp platform.

## Where to find the rest

| Document | What is in it |
|---|---|
| [SETUP.md](SETUP.md) | Install dbt, key pair, profile, if `dbt debug` fails, editor setup, MetricFlow |
| [CHECKPOINTS.md](CHECKPOINTS.md) | What each tag contains, how to save your work, go back to a branch, compare with a tag |
| [COMMANDS.md](COMMANDS.md) | Every command we use in the module, by class |
| [HOMEWORK.md](HOMEWORK.md) | The two homeworks: how to start one, what to submit, the rules |
| [SCENARIO.md](SCENARIO.md) | The story, the raw data, the business questions, the project layout, AI assistants |

Extra material, in files that only appear at the later checkpoints:

- `CLAUDE.md` (from `class-3-end`): the rules of this project, written for AI assistants.
- `airflow/README.md` (from `class-3-end`): the small Airflow project from the Class 3 demo, and how
  to run it.
- `extras/semantic-view/README.md` (from `class-4-end`): the Snowflake semantic view from the Class 4
  demo, and how to try it. `dbt build` does not build it.
