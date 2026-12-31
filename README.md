# quiescent-dbt

Turns Quiescent's usage data into the weekly figures behind
[quiescent-dashboard](https://github.com/quiescent-app/quiescent-dashboard).
[quiescent-data-pipelines](https://github.com/quiescent-app/quiescent-data-pipelines) copies the data from
the app's database, then runs this project.

Only totals leave the daily job. [Why](docs/adr/0001-only-totals-leave-the-daily-job.md).
What each word means: [GLOSSARY.md](GLOSSARY.md).

**New here?** Start with [getting started](docs/getting-started.md), or see
[how the three data repos fit together](docs/how-the-repos-fit-together.md).

## Run it

1. `make setup`
2. `make build`

It invents six months of usage data, builds and tests every model on it, and writes `data/metrics.json`.
No credentials needed.

To build on real rows from the dev database instead, run `make extract` in quiescent-data-pipelines, then
`make build QUIESCENT_RAW=../quiescent-data-pipelines/data/raw`.

Look at any model with `make dbt ARGS="show --select metrics__weekly_totals"`.

## Layers

| Layer | Models | What happens |
| --- | --- | --- |
| bronze | one per raw file | Nothing. A plain copy |
| silver | `users`, `readings`, `visits`, `annotations` | Clear names, UTC times. Team accounts and the welcome guide go |
| gold | `dim_users`, `dim_weeks`, `fact_save`, `fact_user_week` | One row per user, finished week, save, or user and week |
| metrics | `weekly_totals`, `weekly_targets`, `retention`, `domains` | Totals only |
| metrics | `report`, `export` | The totals above in one row, checked for ids, then written to `metrics.json` |

A model is named `<layer>__<name>` and lives in a schema named after its layer.

## The PRD's targets

`metrics__weekly_targets` has one row per target and week.

| Target | Counts | Meets it by | Goal |
| --- | --- | --- | --- |
| `activated` | New users | Saving 3 or more articles in their first 7 days | 60% |
| `opened` | Saves | Being opened within 7 days | none set |
| `annotated` | Articles opened for the first time | Getting a highlight or note within 7 days | 50% |
| `reopened` | Users who opened an article for the first time | Returning to one of them on a later day, within 7 days | 40% |

- A week appears once everyone in it has had their 7 days. After that it only changes when an account closes.
- A row needs at least 5 users behind it (`min_users` in `dbt_project.yml`). The same goes for retention
  and sites. A week with 1 to 4 active users shows their number and not what they did.

The PRD also names save failures, time to "Saved", sign-ins, landing page sign-ups and installs. The app
does not log those yet.

## Known limits

- Past weeks shrink a little when someone closes their account, because all of their rows go.
- The app does not record when an article was marked finished by hand. Such an article counts on the first day
  its reader got furthest in it, and not at all if they never opened it.
- Figures from before the first extract are too low, so expect a jump in that week. Articles deleted before
  then are unknown, which lowers saves, targets and sites. So are the later days of a visit, which lowers
  active users, retention and reopens.

## Add a figure

First time? [Add a figure, step by step](docs/add-a-figure.md) takes you through it with a practice figure.

1. Add a `metrics` model, or a column to one. Totals only, and nothing about fewer than
   `{{ var('min_users') }}` users.
2. Describe it in `_metrics__models.yml` and give it a unit test in `_metrics__unit_tests.yml`.
3. For a new model, add it to `metrics__report`.
4. `make lint build`, then draw it in quiescent-dashboard.
