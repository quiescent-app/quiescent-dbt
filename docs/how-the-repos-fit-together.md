# How the three data repos fit together

Each time the daily job runs, it copies usage data out of the app's database, turns it into weekly totals, and
publishes one file. The dashboard on your laptop reads that file.

```mermaid
flowchart TD
    neon[("App database (Neon)")]
    raw[("Raw files, private S3 bucket")]
    metrics["metrics.json, weekly totals"]
    page["Dashboard on your laptop"]

    neon -->|"quiescent-data-pipelines copies ids, dates and counts"| raw
    raw -->|"quiescent-dbt turns rows into totals"| metrics
    metrics -->|"quiescent-dashboard draws them"| page
```

| Repo | Its job | Written in | Works without credentials |
| --- | --- | --- | --- |
| [quiescent-data-pipelines](https://github.com/quiescent-app/quiescent-data-pipelines) | Copy the data, and run the daily job | Python, SQL, Terraform | `make test`, `make demo` |
| [quiescent-dbt](https://github.com/quiescent-app/quiescent-dbt) | Decide what each figure means and work it out | SQL | `make build` |
| [quiescent-dashboard](https://github.com/quiescent-app/quiescent-dashboard) | Show the figures | Python, HTML, JavaScript | `make demo` |

With Docker, made-up readers can go through all three on your laptop:
[follow the data to the dashboard](https://github.com/quiescent-app/quiescent-data-pipelines/blob/main/docs/getting-started.md#follow-the-data-to-the-dashboard).

## Two rules shape everything

- **Readers' text never leaves the database.** The pipeline copies ids, dates, counts, lengths and site names.
- **Only totals leave the daily job.** Nobody can look up one reader, and what fewer than 5 people did is not
  shown. [Why](adr/0001-only-totals-leave-the-daily-job.md).

## Where does my change go?

| You want to | Start in |
| --- | --- |
| Change how something looks or reads on the page | quiescent-dashboard |
| Change what a figure means, or add one from data we already copy | quiescent-dbt, then quiescent-dashboard |
| Add a figure that needs data we do not copy yet | quiescent-data-pipelines, then the other two |
| Measure something the app does not record yet | The [app](https://github.com/quiescent-app/quiescent), then all three |

## Set up your folder

Keep the repos next to each other. Some commands look for a neighbour by its folder name.

```text
quiescent/                     any name you like
  quiescent/                   the app
  quiescent-data-pipelines/
  quiescent-dbt/
  quiescent-dashboard/
```

New to data work? Start with quiescent-dashboard to see the result, then read quiescent-dbt. Leave
quiescent-data-pipelines for last: it needs the most tools.

## Your first three issues

Find your role and start at 1. Assign yourself before you start. If an issue is taken, take the next one from your
tab on the [board](https://github.com/orgs/quiescent-app/projects/3), which only team members can open. Between your
first and your second issue, [review a data change](#review-a-data-change).

### Developer who likes data

1. {{A1}}. How to pin down a rule with examples before you write the SQL.
2. {{A2}}. What happens to a table when its columns change over time. It needs Docker.
3. {{C1}}. How to count different days instead of rows. Do the practice in
   [Add a figure, step by step](add-a-figure.md) first.

### Developer who likes the web page

1. With a Windows laptop: {{A9}}. Why one command works in one shell and fails in another. Without one: {{A8}}, in
   the app repo. Why figures are only as good as the rows behind them.
2. {{A4}}. Why a share changes in points, not in percent. It waits for {{A3}}. If that is not merged yet, do 3 first.
3. {{A11}}. How a test drives a real browser.

### Designer

1. {{A5}}. Why a figure needs one name and one meaning before people compare it.
2. {{A3}}. Why a percentage of a small group jumps when two people change.
3. {{A12}}. How an empty screen can explain itself. It waits for the command `make demo SAMPLE=first-weeks`, which
   [this pull request](https://github.com/quiescent-app/quiescent-dashboard/pull/10) adds.

### Product manager

1. One of you takes {{A6}}: how to spot one word with two meanings. The other takes {{A7}}: how a goal becomes a rule
   that gives one number. Both need edit rights on the PRD. Then each reviews the other's.
2. Together: {{A10}}. Why we copy only what a figure needs. A developer then removes what you drop.
3. {{C5}}, with a developer. How one sentence from the PRD becomes a count that a test can check. Or {{C6}}. What a
   browser extension may do with data about its users.

### Everyone

{{B1}} is our shared project. You learn what has to be in place before a job may touch real data with nobody watching.
It waits for {{A10}}.

{{B2}} prepares for it. It can also be the first issue of a developer who has Docker. You learn how a login can call
four functions and still read no table.

## Review a data change

A data change is a pull request in quiescent-dbt or quiescent-data-pipelines. Answer these questions in your
[review](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/reviewing-changes-in-pull-requests/reviewing-proposed-changes-in-a-pull-request).
The first two are for quiescent-dbt and need a terminal. No quiescent-dbt yet? Do
[getting started](getting-started.md) first. For the others, a browser is enough.

1. Which figures move, and did the author expect exactly those? In the folder of quiescent-dbt, build `main` and then
   the pull request, on the same day. Put its number in place of 12.

   ```bash
   git switch main
   git pull
   make build
   cp data/metrics.json data/before.json
   git fetch origin pull/12/merge
   git switch --detach FETCH_HEAD
   make build
   diff <(tr '{' '\n' < data/before.json) <(tr '{' '\n' < data/metrics.json)
   ```

   Both builds have to end with `ERROR=0`. After a failed build, `data/metrics.json` is still the file from `main`, so
   `diff` prints nothing.

   `pull/12/merge` is the pull request, already merged with `main`. `tr` puts every row on its own line. `<` is a row
   from `main`, and `>` is the same row in the pull request. If 2 saves made a user activated, and not 3, you would see
   lines like these:

   ```text
   < "data_as_of":"2026-12-31T18:30:54Z","is_sample":true,"weekly_totals":[
   > "data_as_of":"2026-12-31T18:31:05Z","is_sample":true,"weekly_totals":[
   < "target":"activated","goal":0.6,"week":"2026-06-29","counted":8,"met":3},
   > "target":"activated","goal":0.6,"week":"2026-06-29","counted":8,"met":7},
   ```

   `data_as_of` always differs: it is the time of the build. If a figure moves that the pull request does not name, ask
   why. If nothing else moves, the made-up data may not hold the case that the author repaired. Then the second
   question matters most.

   Does the pull request add a column? Then every row of that table differs. Compare again without the new column. Put
   its name in place of `note_writers`:

   ```bash
   diff <(tr '{' '\n' < data/before.json) <(tr '{' '\n' < data/metrics.json | sed -E 's/,"note_writers":[^,}]*//')
   ```
2. Does a unit test fail without the change? Take the models from `main`, and keep the new tests:

   ```bash
   git restore --source main 'models/*.sql'
   make build
   git restore .
   ```

   `make build` has to fail and name a test from the pull request. If it says `Unable to find model` or
   `Invalid column name`, the pull request adds a model or a column, and this failure proves nothing. Then break a rule
   yourself, in a line that the pull request adds. For example, let small groups through: put `1` in place of
   `var('min_users')`, or `true` in place of `not activity.is_hidden`. Run `make build` again. Now a unit test has to
   fail. Undo it with `git restore .`

   Do not change an older line, or `min_users` in `dbt_project.yml`. That breaks older tests and proves nothing.

   When you are done, `git switch main` takes you back.
3. Does the table still have one row per thing that its description names? The description is in the `.yml` file next
   to the SQL. A `join` can double rows, and a `unique` test notices that.
4. Does the word in [`GLOSSARY.md`](../GLOSSARY.md) still mean what the SQL does?
5. In quiescent-data-pipelines: does anything new leave the database? Open "Files changed" in the pull request. Does it
   touch `TABLES` in
   [`pipelines/__main__.py`](https://github.com/quiescent-app/quiescent-data-pipelines/blob/main/pipelines/__main__.py), or
   [`sql/analytics_schema.sql`](https://github.com/quiescent-app/quiescent-data-pipelines/blob/main/sql/analytics_schema.sql)?
   These links show `main`, without the change. Text that readers wrote or read must never be in there.
