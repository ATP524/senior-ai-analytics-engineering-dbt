# Checkpoints (git tags)

The repository has one **tag** for each important state of the project. A tag is a name for one
saved state. You use tags to start a class or a homework from the right place, to catch up if you
fall behind, and to compare your work with ours.

| Tag | State of the project | Use it to |
|---|---|---|
| `class-1-start` | Empty project: the ticketing source declared, one model | Start Class 1 |
| `class-1-end` | Ticketing staging models and a first business answer | Start Class 2 |
| `class-2-end` | Ticketing marts (facts and dimensions), tests, docs | Start Homework 1 |
| `class-3-start` | The project with the cashless side added | Start Class 3 |
| `class-3-end` | A macro, an incremental model, a unit test, source freshness, the Airflow example | Start Class 4 |
| `class-4-end` | Semantic models and metrics | Start Homework 2 |

All tags are in the repository from the first day.

## How to use a tag

**See which tags you have**, and get any that are missing:

```bash
git fetch --tags
git tag
```

**Start working from a tag.** Create a branch of your own that starts there. Pick any branch name:

```bash
git switch -c my-class-2 class-1-end
```

Do this at the start of every class, with the tag from the table. You start each class from our
state, not from your branch of the class before, so a mistake from last week does not follow you.

**Save your work before you move.** If you have changes that are not committed, git refuses to
switch or carries the changes with you. Commit them on your branch first:

```bash
git add -A
git commit -m "My work from class 1"
```

A commit stays on your computer. Nobody else sees it, and it does not change the course repository.
Only `git push` sends something out, and the [setup guide](SETUP.md#3-get-the-project) switches push off for this repository.

Your `profiles.yml` is ignored by git. It stays in the folder when you switch, so you set it up once.

**Go back to a branch you made before:**

```bash
git branch                 # lists your branches; the star marks where you are
git switch my-class-1
```

**Compare your work with a tag**, without leaving your branch:

```bash
git diff class-2-end                             # everything that differs from the tag
git diff class-2-end -- models/marts             # only one folder
git show class-2-end:models/marts/fct_ticket_orders.sql # print one file as it is at a tag
```

**After you switch, build once** with `dbt build`, so the tables in your Snowflake schema match the
code you are now looking at.

## Do not push to this repository

You may have write access to it. Please do not use it. Switch push off on your clone, once:

```bash
git remote set-url --push origin no_push
```

After this, `git push` stops with an error on your computer, and `git fetch` still works. Committing
is not affected: commit as often as you like.

- **Clone** it and keep your work on local branches of your own. If you want your work on GitHub too,
  **fork** the repository to your own account and push to your fork.
- Never push branches, tags or commits to this repository.
- Homework is submitted as a zip on the bootcamp platform, not as a pull request.
