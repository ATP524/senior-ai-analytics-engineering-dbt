# The scenario

The company, the raw data and the questions behind the project, how the project is laid out, and
what we use AI assistants for.

## The story

**Encore Live** is a company that runs four music festivals, once a year each:

| Festival | City |
|---|---|
| Desert Echo | Tucson, US |
| Tidal Bloom | Lisbon, PT |
| Neon Pines | Portland, US |
| Harbor Lights | Toronto, CA |

We have the data for two seasons, 2025 and 2026. That makes 8 *festival editions* (for example
"Tidal Bloom 2026"). Every edition runs from Friday to Sunday.

The raw data comes from three operational systems. Each one is loaded, as it is, into its own schema
in Snowflake. Everybody reads the same raw schemas; nobody writes to them.

| Schema | System | Tables |
|---|---|---|
| `FESTIVAL_TICKETING` | Ticket sales and gate entry | `festivals`, `ticket_types`, `customers`, `ticket_orders`, `check_ins` |
| `FESTIVAL_CASHLESS` | Cashless wristband payments on site | `vendors`, `purchases` |
| `FESTIVAL_BOOKING` | Artist booking and scheduling | `artists`, `performances` |

The raw data is not clean. Money is stored in cents, the same value is spelled in several ways, some
rows were loaded twice. Finding and fixing these problems is part of the work.

Questions the business wants answered by the end of the module:

- How much ticket revenue did each festival edition make?
- How many people actually came, each day?
- How much do people spend on site, and on what?
- What happened on the Saturday of Neon Pines 2026?

## Who builds what

- **In the live classes** we build the ticketing side.
- **In the homeworks** you build the cashless side (vendors and purchases). How to start a homework
  and the rules for both: [HOMEWORK.md](HOMEWORK.md).
- The booking side (artists and performances) is extra material, for practice.

## Project layout

```
models/
  staging/     one model per raw table: rename, cast, clean. Built as views.
               Named stg_<source>__<table>, e.g. stg_ticketing__ticket_orders.
    ticketing/ one subfolder per source system. Each subfolder has a _sources.yml
    cashless/  that declares the raw tables of that system.
    booking/
  marts/       facts, dimensions and answers for the business. Built as tables.

               Every model is two files with the same name, side by side:
                 fct_ticket_orders.sql   the select
                 fct_ticket_orders.yml   its description, tests, and (Class 4) its metrics
               Files that start with _ are not about one model: _sources.yml,
               _unit_tests.yml, _metrics.yml (metrics built from other metrics).
macros/        reusable pieces of SQL
tests/         singular tests (a query that must return no rows)
homework/      homework instructions
HOMEWORK.md    how to start a homework, what to submit, the rules for both
airflow/       extra material from Class 3: a small Airflow project that runs this dbt project
extras/        extra material from Class 4: the same metrics as a Snowflake semantic view
.claude/       a skill that teaches Claude Code to answer questions with our metrics (Class 4)
CLAUDE.md      the rules of this project, written for AI assistants (from Class 3)
```

Some of these folders only appear at the later checkpoints.

## AI assistants (optional)

You may use an AI assistant in this module. The rule is: **you own what you commit**. Read it, run
it, check the numbers.

What we show in class, with Claude Code:

- **`CLAUDE.md`** (from `class-3-end`): the rules of this project, written for the assistant. Naming,
  the form of a staging model, the business rules that are easy to get wrong, how to check the
  work. Claude Code reads it by itself at the start of a session. Read it too: it is a short summary
  of how we work in this module, and a model for the file you would write in your own project.
- **The official dbt skills** (`dbt-labs/dbt-agent-skills`): instructions that teach the assistant how
  to work in a dbt project (write models, add tests, write unit tests, and so on).
- **A skill of this project**, in `.claude/skills/querying-metrics-with-metricflow` (from
  `class-4-end`): it tells the assistant to answer business questions by running `mf query` on our
  metrics, and not by writing its own SQL.
- **The dbt MCP server**: it lets the assistant ask dbt about the project, for example the lineage of
  a model. `.mcp.json.example` (from `class-4-end`) is a starting point: copy it to `.mcp.json` and
  write your own paths in it. Without a dbt platform account, the tools that read the project work
  (lineage, model details, the dbt commands); the tools that query metrics do not, and that is why we
  use `mf`.
