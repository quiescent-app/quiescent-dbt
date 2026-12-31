# Add a figure, step by step

This guide takes one figure from a question to a chart: how many readers wrote a note each week. It is
practice, so there is nothing to commit. A real figure takes the same steps.

Do [getting started](getting-started.md) first. You need the dashboard next to this repo as well. Run this in the
folder of quiescent-dbt, and skip the second line if you have the dashboard already:

```bash
git pull
git clone https://github.com/quiescent-app/quiescent-dashboard.git ../quiescent-dashboard
make build
```

`make build` has to end with `ERROR=0`. Stay in this folder until step 7.

## 1. Write down the question

- The question: how many readers write a note each week?
- What the answer changes: if few do, we make notes easier to find.

If no answer would change what the team does, pick another figure.

Our answer is one number per week. So it becomes a column in the model `metrics__weekly_totals`, which has one row
per finished week. Any other kind of figure needs [its own model](#if-your-figure-needs-its-own-model).

## 2. Look at the rows

`metrics__weekly_totals` adds up the table `gold__fact_user_week`, so look there. [Layers](../README.md#layers) lists
the other tables.

```bash
make dbt ARGS='show --limit 20 --inline "select user_id, week, highlights, notes from gold.gold__fact_user_week"'
```

You should see rows like these. Yours differ, because the made-up data moves with the date.

```text
| user_id              |       week | highlights | notes |
| -------------------- | ---------- | ---------- | ----- |
| 21b8c26b-c023-43a... | 2026-12-07 |          7 |     3 |
| bd023447-34aa-43f... | 2026-12-21 |          1 |     0 |
```

Each row is one reader in one week. So we count the rows of a week that have at least one note.

Without `--limit`, `show` prints 5 rows. It never prints more than 6 columns, so name the ones you want.

## 3. Write the expected answers first

Open `models/metrics/_metrics__unit_tests.yml`. The first test gives made-up rows to `metrics__weekly_totals`. The
rows that must come out are under `expect`. Add `note_writers` to each of the three, after `notes`:

| Row | What happens in that week | Add |
| --- | --- | --- |
| `week: 2026-03-02` | 5 readers are active, and each writes 2 notes | `note_writers: 5` |
| `week: 2026-03-09` | Nobody is active | `note_writers: 0` |
| `week: 2026-03-16` | Only 4 readers are active, so we hide what they did | `note_writers: null` |

Mind the commas: the first row now holds `notes: 10, note_writers: 5, readings_finished: 5`. Run the test:

```bash
make dbt ARGS="build --select metrics__weekly_totals"
```

It fails, and that is right. The test asks for a column that does not exist yet:

```text
Invalid column name: 'note_writers' in unit test fixture for expected output.
```

## 4. Add the column

Open `models/metrics/metrics__weekly_totals.sql`. In the block `activity`, add this below the line that ends with
`as notes,`. Copy the spaces at the start too.

```sql
        count(*) filter (where user_weeks.notes > 0) as note_writers,
```

In the last `select`, add this below the line that ends with `as notes,`:

```sql
    case when not activity.is_hidden then activity.note_writers end as note_writers,
```

`is_hidden` is true in a week with 1 to 4 active users. The column stays empty then.

Run the command from step 3 again. It ends with `ERROR=0`. Now look at your figure:

```bash
make dbt ARGS='show --inline "select week, active_users, notes, note_writers from metrics.metrics__weekly_totals order by week"'
```

```text
|       week | active_users | notes | note_writers |
| ---------- | ------------ | ----- | ------------ |
| 2026-06-29 |            6 |     5 |            2 |
| 2026-07-06 |           11 |     4 |            3 |
| 2026-07-13 |           20 |     9 |            5 |
```

Your numbers can differ. Ask whether they make sense: `note_writers` can never be larger than `active_users` or
`notes`.

## 5. Ask whether it could describe one person

The page never shows what people did in a week with 1 to 4 active users
([why](adr/0001-only-totals-leave-the-daily-job.md)). `is_hidden` takes care of that, and for most columns it is
enough. The size of the group counts, not how many people in it did something. "2 of 29 people came back" may be
shown, because nobody can tell which two.

Our figure needs more, because of the number next to it. The page also shows how many notes were written. With one
note writer, that number says what this one person did. So we hide our figure when 1 to 4 readers wrote a note.

This goes further than [our decision](adr/0001-only-totals-leave-the-daily-job.md), which counts everyone who was
active. Ask in your issue before you do the same.

Write the example first. In the same unit test, under `given`, change `2 as notes` to `i as notes`. `i` runs from 0
to 4, so the five readers now write 0, 1, 2, 3 and 4 notes. Together that is still 10, but only four of them wrote
any. So change `note_writers: 5` to `note_writers: null`, and run the command from step 3. It fails:

```text
actual differs from expected:

@@ ,week      ,new_users,...,notes,note_writers,readings_finished
→  ,2026-03-02,5        ,...,10   ,NULL→4      ,5
```

`NULL→4` means that the test expects nothing and the SQL says 4. In the last `select`, replace the line from step 4
with this:

```sql
    case
        when activity.is_hidden then null
        when activity.note_writers between 1 and {{ var('min_users') - 1 }} then null
        else activity.note_writers
    end as note_writers,
```

`min_users` is 5 and comes from `dbt_project.yml`. Run the command again: `ERROR=0`.

A real figure keeps both examples in its test: 5 people, who are shown, and 4, who are not.

## 6. Describe it and check everything

In `models/metrics/_metrics__models.yml`, add this below `- name: notes`:

```yaml
      - name: note_writers
        description: Readers who wrote a note. Empty if 1 to 4 did.
```

```bash
make lint build
```

`make lint` checks how the SQL is laid out. `make build` tests everything and writes `data/metrics.json`, the file
that the dashboard reads. It ends with `ERROR=0`.

## 7. Draw it

Go to the dashboard:

```bash
cd ../quiescent-dashboard
```

Open `quiescent_dashboard/dashboard.html` and find `const GROWTH`. Add this below the line with `active_users`:

```js
  ['note_writers', 'Note writers', 'People who wrote a note.', 'people'],
```

That is the column, the title, the line below the title, and the word in the small box that appears when you point
at the chart. Now open the page on the file that you just built:

```bash
QUIESCENT_METRICS=../quiescent-dbt/data/metrics.json make dashboard
```

The page says "Sample data, not real figures" at the top. Under Growth there is a fourth chart, Note writers. Its
number is smaller than the one of Active users.

Point at the left end of the chart, where the line is missing. The box says "Not shown" and "Fewer than 5 active
users". The second part is wrong for our figure: more people were active, but fewer than 5 wrote a note. In a real
pull request you correct those words too. They are in `drawTotals`.

## 8. Undo it

Press Ctrl+C in the terminal. Then run:

```bash
git restore quiescent_dashboard
git status
cd ../quiescent-dbt
git restore models
git status
```

Both times you should see `nothing to commit, working tree clean`.

## When the figure is real

[How we work](https://github.com/quiescent-app/.github/blob/main/CONTRIBUTING.md) explains branches and reviews. A
figure takes two pull requests:

1. quiescent-dbt: the SQL, its unit test and its description. If the figure brings a new word, explain it in
   [`GLOSSARY.md`](../GLOSSARY.md).
2. quiescent-dashboard, once the first one is merged: the chart, a new `sample/metrics.json`, and the two pictures
   `docs/dashboard-light.png` and `docs/dashboard-dark.png`. People can see this change, so it needs before and after
   screenshots, and approval from the project owner before the merge.

Make the new sample in the folder of quiescent-dbt. After that, `make demo` in quiescent-dashboard shows your figure.

```bash
git switch main
git pull
make build
cp data/metrics.json ../quiescent-dashboard/sample/metrics.json
```

`sample/metrics.json` is one long line, so git cannot merge two versions of it. Did somebody else change it too? Do
not repair it by hand. Run these four lines again and commit the new file. Then take both pictures again.

Take the two pictures from `make demo` in Chrome, with the page 1240 wide. Each picture is 1860 pixels wide, because
it is 1.5 times as sharp as normal. On Windows, press Ctrl+Shift+I in step 1, and Ctrl in place of Cmd after that.

1. Cmd+Option+I opens the developer tools. Then Cmd+Shift+M opens the device toolbar.
2. Under "Dimensions", choose "Edit…", then "Add custom device". Give it a name, width 1240, height 900, device pixel
   ratio 1.5 and the type "Desktop". Then choose it under "Dimensions".
3. Cmd+Shift+P opens a list of commands. Choose "Emulate CSS prefers-color-scheme: light", then "Capture full size
   screenshot". Do the same with "dark".
4. Chrome saves both in your downloads, under other names. Move them to `docs/` and give them the two names from above.

## If your figure needs its own model

A row per site, or per group of new users, does not fit in `metrics__weekly_totals`. The steps stay the same, but you
touch more places. The first five are in `models/metrics`:

1. `metrics__<name>.sql`. Copy the closest model.
   [`metrics__domains.sql`](../models/metrics/metrics__domains.sql) is the shortest, and its last line leaves out
   groups of fewer than 5 people.
2. `_metrics__models.yml`: a description that starts with "One row per", and a `unique` test on the column that tells
   the rows apart. `metrics__retention` shows it for two columns.
3. `_metrics__unit_tests.yml`: a test for your model, with a group of 5 people and one of 4.
4. `metrics__report.sql`: a block like `sites`, a column in the last `select`, and a `cross join`. Without them your
   figure never gets into `metrics.json`.
5. `report_of_a_new_product_has_empty_lists`, the last unit test: your model as one more input with `rows: []`, and
   its empty list under `expect`.
6. The table under [Layers](../README.md#layers) in the README: the name of your model.
7. `dashboard.html`: a section of its own. `drawSites` is the simplest to copy.

## Errors you may meet

dbt runs the unit tests before it builds a model. So a typing error in the SQL also shows up as an error "in
unit_test". Look for one of these lines in the message:

- `Invalid column name: 'note_writers' in unit test fixture for expected output.` See step 3, or compare the spelling.
- `Values list "user_weeks" does not have a column named "days_active"`. The SQL reads a column that is not in the
  made-up rows. If you added it to a gold model, add it under `given` too, in the test that the message names. Every
  `select` there needs it, at the same place.
- `Set operations can only apply to expressions with the same number of result columns`. One `select` under `given`
  does not have the new column yet.
- `Parser Error: syntax error at or near "coalesce"`. The line above most likely has no comma at its end.
- `Syntax error near line 35`, with the name of a `.yml` file. A comma is missing in that line, or the number of
  spaces at its start is wrong. Compare it with the lines around it. If it is a description with a colon, put the
  description in quotes.
- `depends on a node named 'metrics__<name>' which was not found`. Your new model is not an input of
  `report_of_a_new_product_has_empty_lists` yet.
- `LT02 | Expected indent of 8 spaces.` The layout of the SQL is off. `make format` repairs it.
- `Referenced column "opened" not found in FROM clause!` You looked for the text 'opened' with `show --inline`, and the
  shell took the quotes away. This way they stay:
  `make dbt ARGS="show --inline \"select week, met from metrics.metrics__weekly_targets where target = 'opened'\""`
- ``No rule to make target `build'``. You are in the folder of quiescent-dashboard. `make build` belongs to
  quiescent-dbt.
- `Nothing to show yet.` in place of your chart. The file has no such column. Start the page as in step 7, because
  `make demo` reads another file. Does the terminal say `address already in use`? Then an older dashboard is still
  running. Press Ctrl+C in its terminal and start again. If the chart stays empty, compare the name in `GROWTH` with
  your column.
- `The figures did not load. Could not read ../quiescent-dbt/data/metrics.json.` Run `make build` in quiescent-dbt, and
  keep the two folders next to each other.
