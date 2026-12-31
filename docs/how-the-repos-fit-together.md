# How the three data repos fit together

Once a day, a job copies usage data out of the app's database, turns it into weekly totals, and publishes one
file. The dashboard on your laptop reads that file.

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
| [quiescent-data-pipelines](https://github.com/quiescent-app/quiescent-data-pipelines) | Copy the data, and run the daily job | Python, SQL, Terraform | `make test` |
| [quiescent-dbt](https://github.com/quiescent-app/quiescent-dbt) | Decide what each figure means and work it out | SQL | `make build` |
| [quiescent-dashboard](https://github.com/quiescent-app/quiescent-dashboard) | Show the figures | Python, HTML, JavaScript | `make demo` |

The code and guide of quiescent-data-pipelines are not on `main` until its
[pull request 1](https://github.com/quiescent-app/quiescent-data-pipelines/pull/1) is merged. Until then, run
`git switch feat/mark/extract-from-neon` after cloning it.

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
