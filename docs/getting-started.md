# Getting started with quiescent-dbt

For your first day in this repo. You need some SQL and no experience with dbt. You need no credentials:
everything here runs on made-up data.

First time in the data repos? Read [how the three fit together](how-the-repos-fit-together.md).

## Install

- [Git](https://git-scm.com/downloads) and `make`. On a Mac, `xcode-select --install` gives you both.
- [uv](https://docs.astral.sh/uv/getting-started/installation/), which installs Python and everything else. Open a
  new terminal afterwards, because the old one does not find `uv`.

These steps were tried on a Mac. On Windows, use
[WSL](https://learn.microsoft.com/windows/wsl/install), because the Makefile needs a Unix shell. Nobody has
tried that yet, so tell us how it goes.

## Run it

Start in the folder that holds your Quiescent repos.

```bash
git clone https://github.com/quiescent-app/quiescent-dbt.git
cd quiescent-dbt
make setup
make build
```

`make build` invents usage data, builds every table and tests it. It worked if the summary says `ERROR=0` and
the file `data/metrics.json` exists.

Look at a table:

```bash
make dbt ARGS="show --select metrics__weekly_totals"
```

## Five words you will meet

- **dbt**: a tool that runs SQL files in the right order and tests the results.
- **Model**: one SQL file in `models/`. It holds one `select`, and dbt saves the result as a table.
- **`ref('...')`**: how a model names another model it reads from. dbt works out the order from these.
- **Data test**: a check on finished tables, such as "this column is never empty".
- **Unit test**: a few made-up rows in, the exact rows we expect out. It checks the logic of one model.

The database is DuckDB. It is a single file on your laptop, so there is no server to start.

## Read these, in this order

Follow one figure, activated users, from raw data to the published file.

1. [`GLOSSARY.md`](../GLOSSARY.md): what "user", "save" and "activated user" mean here.
2. [`silver__users.sql`](../models/silver/silver__users.sql): raw accounts, without the team's own.
3. [`gold__dim_users.sql`](../models/gold/gold__dim_users.sql): one row per user, and whether they activated.
   A `dim` table lists things, such as users or weeks. A `fact` table lists what happened, such as saves.
4. [`metrics__weekly_targets.sql`](../models/metrics/metrics__weekly_targets.sql): people become totals, and
   small groups drop out.
5. [`_gold__unit_tests.yml`](../models/gold/_gold__unit_tests.yml): the examples that pin the rules down.

Then read [Layers](../README.md#layers) in the README. It will make sense now.

## First task: break a rule and see what notices

This is practice, so there is nothing to commit.

1. In `models/gold/gold__dim_users.sql`, change `first_saves.saves >= 3` to `first_saves.saves >= 2`.
2. Run `make build`. It fails, and names the test `third_save_must_come_within_7_days_of_signing_up`.
3. Find that test in `models/gold/_gold__unit_tests.yml`. Work out why the user called `too late` now counts
   as activated.
4. Notice the many `SKIP` lines. dbt does not build tables on top of one that failed its test, so a wrong
   figure is never published.
5. Undo the change with `git restore models`, and check that `make build` passes again.

## See your figures on the dashboard

With quiescent-dashboard checked out next to this repo, run this in that folder:

```bash
QUIESCENT_METRICS=../quiescent-dbt/data/metrics.json make dashboard
```

## Next

Find [your first three issues](how-the-repos-fit-together.md#your-first-three-issues) and read
[how we work](https://github.com/quiescent-app/.github/blob/main/CONTRIBUTING.md). To add a figure, follow
[Add a figure, step by step](add-a-figure.md). Run `make lint build` before you open a pull request.
