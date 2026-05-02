# Project Health Scoring Agent

Ingests ERP project metrics, scores each project 1–10, detects trends, triggers alerts, and outputs a JSON report + terminal dashboard. Runs on demand or on a weekly schedule.

## Folder Structure

```
project_health_agent/
├── agent/
│   ├── db.py           → SQLite connection wrapper
│   ├── ingestion.py    → pulls raw metrics via SQL queries
│   ├── scoring.py      → applies rule bands → 1-10 per dimension → weighted composite
│   ├── trend.py        → compares vs last run → UP / DOWN / STABLE / NEW
│   ├── alerts.py       → threshold checks → CRITICAL / WARNING / OK + hints
│   └── reporter.py     → rich terminal dashboard + JSON writer
├── config/
│   └── rules.json      ← edit to retune scoring, no code changes needed
├── data/
│   └── erp.db          ← auto-generated SQLite from seed SQL
├── outputs/
│   ├── history.json    ← baseline for next week's trend
│   └── report_YYYY-MM-DD.json
├── seed_expanded.sql   → ERP data seed
├── init_db.py          → seeds database
├── main.py             → entry point
└── requirements.txt
```

## Setup & Run

```bash
pip install -r requirements.txt

python main.py               # run once (auto-inits DB on first run)
python main.py --reinit-db   # force DB rebuild + run
python main.py --schedule    # run now + every Monday at 08:00
```

## How Scoring Works

Each project is scored across 5 dimensions using configurable band ranges in `config/rules.json`:

| Dimension         | Weight | Input                        |
|-------------------|--------|------------------------------|
| Milestone %       | 35%    | Avg completion across milestones |
| Task Velocity     | 25%    | completed/planned ratio (4 wks) |
| EOD Consistency   | 15%    | Submission rate (20 days)    |
| Team Size         | 10%    | Number of team members       |
| Deadline Proximity| 15%    | Days remaining to deadline   |

**Alert levels** (configurable in `rules.json`):
- `CRITICAL` → score ≤ 4.0
- `WARNING`  → score ≤ 6.0
- `OK`       → score > 6.0

## Tuning

Edit `config/rules.json` to change weights, band thresholds, or alert cutoffs — no code changes needed.
