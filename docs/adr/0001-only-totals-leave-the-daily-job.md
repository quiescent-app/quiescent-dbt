# Only totals leave the daily job

The warehouse is rebuilt from the raw files on every run and thrown away with the machine. The only thing
people can open is `metrics.json`, which holds totals and no row about one person. The Chrome Web Store's
Limited Use policy lets people read user data only when it is "aggregated and anonymized and used for
internal operations", and a user id next to site names and times is neither of the first two.

What people did is only shown for groups of at least 5. Below that, a figure can describe someone in
particular. Target, retention and site rows are left out, and a week with 1 to 4 active users shows how many
they were and not what they did.

## Considered options

- **Publish the gold tables.** Anyone with the file could follow one reader from article to
  article.
- **Share the database and ask people not to look.** A copy on a laptop outlives the account it describes,
  and the privacy page promises deletion within 30 days.

## Consequences

Nobody can look up a single user, or slice a chart in a way this project has not prepared. A new question
means a new `metrics` model. While there are few users, most target, retention and site figures stay empty.

The floor counts the people in a group, not the ones who acted, and figures can be combined within one file
or between two. So `metrics.json` stays inside the team. Freezing past weeks would hide what changes when an
account closes, but would also keep figures about people who asked to be deleted.
