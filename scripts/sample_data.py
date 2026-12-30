"""Write made-up usage data to data/sample/, shaped like the real extract.

    python scripts/sample_data.py

The same people every time, moved so that the newest ones signed up this week.
"""

import json
import random
import tempfile
import uuid
from datetime import datetime, time, timedelta, timezone
from pathlib import Path

import duckdb

SAMPLE = Path("data/sample")
WEEKS = 26
DAY = timedelta(days=1)

# The files quiescent-data-pipelines writes. Keep the two in step.
COLUMNS = {
    "users": {
        "id": "uuid",
        "created_at": "timestamptz",
        "is_internal": "boolean",
    },
    "reader_resources": {
        "id": "uuid",
        "user_id": "uuid",
        "source_type": "varchar",
        "source_domain": "varchar",
        "status": "varchar",
        "word_count": "integer",
        "is_welcome_guide": "boolean",
        "created_at": "timestamptz",
        "deleted_on": "date",
    },
    "reader_sessions": {
        "id": "uuid",
        "user_id": "uuid",
        "resource_id": "uuid",
        "initial_progress": "integer",
        "progress": "integer",
        "created_at": "timestamptz",
        "updated_at": "timestamptz",
        "ended_at": "timestamptz",
        "active_days": "date[]",
        "deleted_on": "date",
    },
    "reader_annotations": {
        "id": "uuid",
        "user_id": "uuid",
        "resource_id": "uuid",
        "kind": "varchar",
        "highlight_length": "integer",
        "note_length": "integer",
        "created_at": "timestamptz",
        "deleted_on": "date",
    },
}

# Most saved first. The last ones have too few readers to be shown.
DOMAINS = [
    "essays.example",
    "science-weekly.example",
    "longreads.example",
    "engineering-blog.example",
    "city-news.example",
    "history-notes.example",
    "design-journal.example",
    "economics.example",
    "philosophy.example",
    "open-research.example",
    "garden-letters.example",
    "tiny-newsletter.example",
    "family-blog.example",
    "intranet.example",
]
DOMAIN_WEIGHTS = [34, 26, 21, 17, 13, 10, 8, 6, 5, 4, 3, 0.15, 0.1, 0.05]

rng = random.Random(7)
# When the daily job last ran, so two builds on one day see the same rows.
now = datetime.combine(datetime.now(timezone.utc), time(2), timezone.utc)
this_monday = datetime.combine(now, time(), timezone.utc) - now.weekday() * DAY


def new_id() -> str:
    return str(uuid.UUID(int=rng.getrandbits(128), version=4))


def chance(probability: float) -> bool:
    return rng.random() < probability


def moment(start: datetime, days: float) -> datetime:
    """A random time in the `days` after `start`."""
    return start + rng.random() * days * DAY


def read_article(tables, user, article, saved_at, keenness) -> None:
    """Open an article a few times, highlight in it, and maybe finish it."""
    opened_at = saved_at + rng.expovariate(1 / 2.5) * DAY
    progress, finished = 0, chance(0.45 * keenness + 0.1)
    for _ in range(1 + chance(0.4 * keenness) + chance(0.2 * keenness)):
        if opened_at >= now:
            break
        start, progress = progress, min(100, progress + rng.randint(15, 70))
        closed_at = opened_at + rng.randint(2, 40) * DAY / 1440
        days = {opened_at.date()}
        if chance(0.05) and closed_at + 2 * DAY < now:  # read on in the same visit
            closed_at += 2 * DAY
            days.add(closed_at.date())
        tables["reader_sessions"].append(
            {
                "id": new_id(),
                "user_id": user,
                "resource_id": article["id"],
                "initial_progress": start,
                "progress": 100 if finished else progress,
                "created_at": opened_at,
                "updated_at": closed_at,
                "ended_at": closed_at,
                "active_days": sorted(days),
                "deleted_on": article["deleted_on"],
            }
        )
        article["status"] = "finished" if finished else "reading"
        if chance(0.55 * keenness):
            for _ in range(rng.randint(1, 4)):
                note = rng.randint(12, 240) if chance(0.3) else None
                tables["reader_annotations"].append(
                    {
                        "id": new_id(),
                        "user_id": user,
                        "resource_id": article["id"],
                        "kind": "note" if note else "highlight",
                        "highlight_length": rng.randint(20, 400),
                        "note_length": note,
                        "created_at": opened_at + DAY / 1440,
                        "deleted_on": article["deleted_on"],
                    }
                )
        if finished:
            break
        opened_at = moment(closed_at, 8)


def add_article(tables, user, saved_at, keenness, guide=False) -> None:
    article = {
        "id": new_id(),
        "user_id": user,
        "source_type": "url",
        "source_domain": (
            "quiescent.app" if guide else rng.choices(DOMAINS, DOMAIN_WEIGHTS)[0]
        ),
        "status": "not_started",
        "word_count": int(rng.lognormvariate(7.2, 0.6)),
        "is_welcome_guide": guide,
        "created_at": saved_at,
        "deleted_on": now.date() if chance(0.04) else None,
    }
    tables["reader_resources"].append(article)
    if chance(0.45 + 0.4 * keenness):
        read_article(tables, user, article, saved_at, keenness)


def add_user(tables, first_day, days, is_internal=False) -> None:
    # A seed of their own, so nobody's history depends on the people before them.
    rng.seed(len(tables["users"]))
    user, keenness = new_id(), rng.betavariate(2.2, 2)
    joined_at = moment(first_day, days)
    tables["users"].append(
        {"id": user, "created_at": joined_at, "is_internal": is_internal}
    )
    add_article(tables, user, joined_at, keenness, guide=True)
    week, start = 0, joined_at
    while start < now:
        # Most people drop off in the first month, keen ones stay.
        stays = keenness * (0.45 + 0.55 * 0.6**week)
        if week == 0 or chance(stays):
            for _ in range(rng.randint(0, 3) + round(5 * keenness * rng.random())):
                saved_at = moment(start, 7 if week else 2)
                if saved_at < now:
                    add_article(tables, user, saved_at, keenness)
        week, start = week + 1, start + 7 * DAY


def main() -> None:
    tables = {table: [] for table in COLUMNS}
    first_monday = this_monday - WEEKS * 7 * DAY
    signups = [round(6 + week * 1.1 + rng.randint(-3, 4)) for week in range(WEEKS)]
    for _ in range(2):  # the team, which no figure may count
        add_user(tables, first_monday, 1, is_internal=True)
    for week, people in enumerate(signups):
        for _ in range(people):
            add_user(tables, first_monday + week * 7 * DAY, 7)
    for _ in range(5):  # the running week, which no figure shows yet
        add_user(tables, this_monday, (now - this_monday) / DAY)

    SAMPLE.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        for table, columns in COLUMNS.items():
            rows = Path(folder, f"{table}.json")
            rows.write_text(json.dumps(tables[table], default=str))
            duckdb.read_json(str(rows), columns=columns).write_parquet(
                str(SAMPLE / f"{table}.parquet")
            )


if __name__ == "__main__":
    main()
