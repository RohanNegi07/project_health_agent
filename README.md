# 🏥 Project Health Scoring Agent

> An autonomous Python agent that ingests live ERP data, scores every project on five health dimensions, tracks trends over time, raises alerts, and renders a terminal dashboard — all driven by a single JSON config file.

---

## Table of Contents

- [Overview](#overview)
- [Key Features](#key-features)
- [Architecture](#architecture)
- [Project Structure](#project-structure)
- [Database Schema](#database-schema)
- [How It Works — Full Pipeline](#how-it-works--full-pipeline)
  - [Step 1 · Data Ingestion](#step-1--data-ingestion)
  - [Step 2 · Scoring](#step-2--scoring)
  - [Step 3 · Trend Analysis](#step-3--trend-analysis)
  - [Step 4 · Alert Classification](#step-4--alert-classification)
  - [Step 5 · Reporting](#step-5--reporting)
- [Scoring System — Deep Dive](#scoring-system--deep-dive)
  - [Dimensions and Weights](#dimensions-and-weights)
  - [Band Scoring Tables](#band-scoring-tables)
  - [Composite Score Formula](#composite-score-formula)
- [Alert System](#alert-system)
- [Trend Detection](#trend-detection)
- [Configuration Reference](#configuration-reference)
- [Installation and Usage](#installation-and-usage)
- [Output Format](#output-format)
- [Customisation Guide](#customisation-guide)
- [Module Reference](#module-reference)

---

## Overview

The **Project Health Scoring Agent** is a zero-dependency, self-contained Python tool that connects to a SQLite ERP database, computes a health score (1–10) for every project, and gives managers an at-a-glance view of portfolio risk — without any manual data entry.

It is designed to run once a week (every Monday at 08:00 by default) or on-demand, and each run produces:

- A **colour-coded terminal dashboard**
- A **JSON report** saved to `outputs/report_<date>.json`
- A **history snapshot** used to compute score deltas on the next run

---

## Key Features

| Feature | Description |
|---|---|
| **Live ERP metrics** | All scores are derived directly from the database — no manual numbers |
| **Five-dimension scoring** | Task completion, velocity, EOD consistency, team size, deadline proximity |
| **Configurable rules** | Tune bands and weights in `config/rules.json` — no code changes needed |
| **Trend tracking** | Compares each run against the previous one; labels projects UP / DOWN / STABLE / NEW |
| **Alert system** | Classifies projects as OK / WARNING / CRITICAL with human-readable hints |
| **Per-member breakdown** | EOD submission rates and task stats shown for every team member |
| **Scheduler built-in** | One flag enables recurring execution via the `schedule` library |

---

## Architecture

```
+-----------------------------------------------------+
|                      main.py                        |
|   (entry point -- orchestrates the full pipeline)   |
+-----+-----------------------------------------------+
      |
      v
+---------------+    +---------------+    +--------------+
|  ingestion.py |    |  scoring.py   |    |   trend.py   |
|               +--->+               +--->+              |
|  Reads ERP DB |    |  Computes 1-10|    |  UP/DOWN/    |
|  Builds metric|    |  score per    |    |  STABLE/NEW  |
|  dicts        |    |  dimension    |    |  vs history  |
+---------------+    +---------------+    +------+-------+
                             |                   |
                     +-------v-------+           |
                     |  alerts.py    |           |
                     |               |           |
                     |  OK / WARNING |           |
                     |  / CRITICAL   |           |
                     +-------+-------+           |
                             |                   |
                             +-------------------+
                             v
                   +-------------------+
                   |   reporter.py     |
                   |                  |
                   |  Terminal dash   |
                   |  + JSON output   |
                   +-------------------+

Supporting modules:
  db.py       -- SQLite connection wrapper
  init_db.py  -- drops & recreates erp.db from seed SQL
```

---

## Project Structure

```
project_health_agent/
|
+-- main.py                  # Entry point & scheduler
+-- init_db.py               # Database initialiser
+-- seed_expanded.sql        # Sample data (projects, tasks, members, EOD logs)
+-- requirements.txt         # Runtime dependencies (schedule>=1.2.0)
|
+-- agent/
|   +-- __init__.py
|   +-- db.py                # SQLite connection wrapper
|   +-- ingestion.py         # Pulls all metrics from ERP
|   +-- scoring.py           # Rule-based 1-10 composite scorer
|   +-- trend.py             # Score delta & trend labels
|   +-- alerts.py            # OK / WARNING / CRITICAL classifier
|   +-- reporter.py          # Terminal dashboard + JSON writer
|
+-- config/
|   +-- rules.json           # ALL scoring rules live here (edit freely)
|
+-- data/
|   +-- erp.db               # SQLite database (auto-created)
|
+-- outputs/
    +-- history.json         # Previous run snapshot (used for trend delta)
    +-- report_<date>.json   # Per-run health report
```

---

## Database Schema

The agent reads from a **v3 ERP schema** with four tables:

### `projects`

| Column | Type | Description |
|---|---|---|
| `id` | INTEGER PK | Project identifier |
| `name` | TEXT | Project display name |
| `deadline` | TEXT (ISO date) | Target completion date |
| `created_at` | TEXT | Project creation timestamp |

### `members`

| Column | Type | Description |
|---|---|---|
| `id` | INTEGER PK | Member identifier |
| `project_id` | INTEGER FK | References `projects.id` |
| `name` | TEXT | Member full name |
| `role` | TEXT | `'leader'` or `'member'` |

> Only `role = 'member'` rows are counted toward `team_size`. Leaders are excluded.

### `tasks`

| Column | Type | Description |
|---|---|---|
| `id` | INTEGER PK | Task identifier |
| `project_id` | INTEGER FK | References `projects.id` |
| `assigned_to` | INTEGER FK | References `members.id` |
| `title` | TEXT | Task description |
| `status` | TEXT | `'done'`, `'in_progress'`, or `'not_started'` |
| `assigned_date` | TEXT (ISO date) | When the task was assigned |
| `completed_date` | TEXT (ISO date) | When status was set to `'done'` (nullable) |

### `eod_logs`

| Column | Type | Description |
|---|---|---|
| `id` | INTEGER PK | Log entry identifier |
| `project_id` | INTEGER FK | References `projects.id` |
| `member_id` | INTEGER FK | References `members.id` |
| `task_id` | INTEGER FK | References `tasks.id` (nullable) |
| `log_date` | TEXT (ISO date) | The working day this log covers |
| `submitted` | INTEGER | `1` if the member submitted an EOD report, `0` if not |
| `note` | TEXT | Optional EOD note text |

---

## How It Works — Full Pipeline

When you run `python main.py`, the agent executes five sequential steps:

### Step 1 · Data Ingestion

**Module:** `agent/ingestion.py`

The ingestion layer queries the ERP database and produces one **metrics dictionary** per project. Every value is computed directly from raw data — there are no hardcoded numbers anywhere.

**Four computed metrics per project:**

#### `team_size`

```sql
SELECT COUNT(*) FROM members
WHERE project_id = ? AND role = 'member'
```

Counts non-leader team members only.

#### `completion_pct`

```sql
SELECT COUNT(*) AS total,
       SUM(CASE WHEN status = 'done' THEN 1 ELSE 0 END) AS done
FROM tasks WHERE project_id = ?
```

`completion_pct = done / total × 100`

A task remains `in_progress` until a leader explicitly marks it `done`.

#### `velocity_pct`

Measures how efficiently the team is completing assigned work each week, averaged over the last 4 weeks.

For each week in the window:
- `planned` = tasks whose `assigned_date` falls in that week
- `completed` = tasks whose `completed_date` falls in that week

`velocity_pct = average( completed_in_week / planned_in_week ) × 100`

If no tasks were planned in a week, that week is excluded from the average to avoid division-by-zero distortion.

#### `eod_consistency`

Measures how reliably team members submit end-of-day reports, averaged over the last 20 working days.

**Two-step calculation:**
1. For each member → compute their personal submission rate over the window
2. Average all member rates → single project score

This design ensures that one very absent member does not mask another member's perfect record. The score reflects the *average member experience*, not the raw aggregate.

**Additional data pulled per project (for dashboard detail panels — not scored):**

- `project_status` — derived from task completion and deadline: `completed`, `overdue`, `in_progress`, or `not_started`
- `member_eod` — per-member EOD submission counts, rates, and missed dates
- `task_breakdown` — per-member task counts, completion counts, and average days-to-complete

---

### Step 2 · Scoring

**Module:** `agent/scoring.py`  
**Config:** `config/rules.json`

Each of the four raw metrics is converted to a **1–10 dimension score** by looking up which band the value falls in. Band definitions live entirely in `rules.json`.

The five dimension scores are then combined into a **composite score** using a weighted sum:

```
composite = (0.35 × completion_score)
          + (0.25 × velocity_score)
          + (0.15 × eod_score)
          + (0.10 × team_size_score)
          + (0.15 × deadline_score)
```

The result is clamped to `[1.0, 10.0]` and rounded to two decimal places.

If a project has no deadline, the deadline dimension defaults to a neutral score of `5.0`.

---

### Step 3 · Trend Analysis

**Module:** `agent/trend.py`

After scoring, the agent compares each project's composite score against the value stored in `outputs/history.json` from the previous run.

| Condition | Trend Label |
|---|---|
| No previous score | `NEW` |
| Delta >= +0.5 | `UP` |
| Delta <= -0.5 | `DOWN` |
| -0.5 < Delta < +0.5 | `STABLE` |

The delta threshold of `0.5` is defined in `trend.py` as `DELTA_THRESHOLD`. Small fluctuations from rounding or minor task completions are ignored; only meaningful changes trigger a label change.

At the end of every run, the current scores are saved back to `history.json` so they become the baseline for the next run.

---

### Step 4 · Alert Classification

**Module:** `agent/alerts.py`  
**Config:** `config/rules.json` → `alert_thresholds`

Each project is classified into one of three alert levels:

| Level | Condition (composite score) |
|---|---|
| `OK` | Score > 6.0 |
| `WARNING` | 4.0 < Score <= 6.0 |
| `CRITICAL` | Score <= 4.0 |

In addition to the level, the agent generates **human-readable hint strings** pointing to the specific dimensions causing the alert:

- Low task completion (< 5/10 on that dimension)
- Low task velocity (< 5/10)
- Poor EOD consistency (< 5/10)
- Deadline risk (overdue, or deadline score <= 3/10)
- Small team (< 5/10 team size score)
- Named team members with EOD submission rate below 60%

---

### Step 5 · Reporting

**Module:** `agent/reporter.py`

The reporter receives the fully-annotated list of scored projects and produces two outputs:

1. **Terminal dashboard** — a colour-coded table printed to stdout with score bars, trend arrows, alert badges, and expandable detail sections per project
2. **JSON report** — written to `outputs/report_<YYYY-MM-DD>.json` containing all scores, dimensions, raw metrics, trends, alerts, and member-level breakdowns

---

## Scoring System — Deep Dive

### Dimensions and Weights

| Dimension | Source Metric | Weight | Rationale |
|---|---|---|---|
| **Completion** | `completion_pct` | **35%** | Core measure of project progress |
| **Velocity** | `velocity_pct` | **25%** | Rate at which work is being delivered |
| **Deadline** | Days to deadline | **15%** | Time pressure and overdue risk |
| **EOD Consistency** | `eod_consistency` | **15%** | Team communication discipline |
| **Team Size** | `team_size` | **10%** | Capacity to absorb workload |

Weights are stored in `config/rules.json` under the `"weights"` key and can be changed without touching any Python code.

### Band Scoring Tables

All bands are defined in `config/rules.json`. These are the defaults:

#### Completion and Velocity (shared bands)

| Range | Score |
|---|---|
| 90–100% | 10 |
| 75–89% | 8 |
| 60–74% | 6 |
| 40–59% | 4 |
| 20–39% | 3 |
| 0–19% | 1 |

#### EOD Consistency

| Range | Score |
|---|---|
| 90–100% | 10 |
| 75–89% | 8 |
| 60–74% | 6 |
| 40–59% | 4 |
| 0–39% | 2 |

#### Team Size

| Members | Score |
|---|---|
| 8+ | 10 |
| 6–7 | 8 |
| 4–5 | 6 |
| 2–3 | 4 |
| 0–1 | 2 |

#### Deadline (days remaining)

| Days Left | Score |
|---|---|
| 60+ | 10 |
| 30–59 | 8 |
| 14–29 | 6 |
| 7–13 | 4 |
| 0–6 | 2 |
| Overdue (< 0) | 1 |

### Composite Score Formula

```
composite = Σ (weight_i × dimension_score_i)
            for i in [completion, velocity, eod, team_size, deadline]

clamped to [1.0, 10.0]
```

**Example calculation:**

| Dimension | Raw Value | Band Score | Weight | Contribution |
|---|---|---|---|---|
| Completion | 72% | 6 | 0.35 | 2.10 |
| Velocity | 85% | 8 | 0.25 | 2.00 |
| EOD | 91% | 10 | 0.15 | 1.50 |
| Team Size | 5 members | 6 | 0.10 | 0.60 |
| Deadline | 20 days | 6 | 0.15 | 0.90 |
| **Composite** | | | | **7.10** |

Result: `7.10` → **OK** (above the 6.0 warning threshold)

---

## Alert System

Alerts are evaluated after scoring and trend annotation. Each alert object in the JSON output looks like this:

```json
{
  "level": "WARNING",
  "triggered": true,
  "hints": [
    "Low task completion (38.5%)",
    "Deadline risk (11 days left)",
    "Low EOD rate: Alice, Bob"
  ]
}
```

### Alert Thresholds (default)

```json
"alert_thresholds": {
  "critical": 4.0,
  "warning":  6.0
}
```

- Score > `warning` → **OK**
- `critical` < Score <= `warning` → **WARNING**
- Score <= `critical` → **CRITICAL**

---

## Trend Detection

The `outputs/history.json` file stores a minimal snapshot after each run:

```json
[
  { "project_id": 1, "composite_score": 7.45 },
  { "project_id": 2, "composite_score": 4.10 }
]
```

On the next run, the current composite score for each project is compared against this snapshot. The delta and trend label are attached to every scored record before reporting.

Projects that have never been seen before (no entry in history) receive the `"NEW"` label and a `null` delta.

---

## Configuration Reference

All tuning happens in `config/rules.json`. No Python code needs to change.

```jsonc
{
  // Dimension weights -- must sum to 1.0
  "weights": {
    "milestone":  0.35,   // completion_pct weight
    "velocity":   0.25,   // velocity_pct weight
    "eod":        0.15,   // eod_consistency weight
    "team_size":  0.10,   // team_size weight
    "deadline":   0.15    // days_to_deadline weight
  },

  // Alert thresholds (composite score, scale 1-10)
  "alert_thresholds": {
    "critical": 4.0,
    "warning":  6.0
  },

  // Band tables -- each band maps a value range to a 1-10 score
  "milestone_bands":  [ ... ],
  "velocity_bands":   [ ... ],
  "eod_bands":        [ ... ],
  "team_size_bands":  [ ... ],
  "deadline_bands":   [ ... ]
}
```

**Band format:**

```json
{ "min": 75, "max": 89, "score": 8 }
```

- `min` and `max` are inclusive
- If a value matches no band, it defaults to a score of `1.0`
- Bands are evaluated in order; the first match wins

---

## Installation and Usage

### Prerequisites

- Python 3.10+
- SQLite (bundled with Python's standard library — no installation needed)

### Install

```bash
git clone https://github.com/your-org/project_health_agent.git
cd project_health_agent
pip install -r requirements.txt   # only 'schedule' is needed for the scheduler
```

### Initialise the Database

```bash
python main.py --reinit-db
```

This drops any existing `data/erp.db`, recreates it from `seed_expanded.sql`, and then runs the full agent pipeline.

Alternatively, to initialise the database without running the agent:

```bash
python init_db.py
```

### Run Once

```bash
python main.py
```

The database is auto-initialised on first run if `data/erp.db` does not exist.

### Run on a Weekly Schedule

```bash
python main.py --schedule
```

Runs immediately, then repeats every Monday at 08:00. Requires the `schedule` library. Press `Ctrl+C` to stop.

### CLI Reference

| Flag | Effect |
|---|---|
| *(none)* | Run the full pipeline once |
| `--reinit-db` | Drop and recreate `erp.db`, then run |
| `--schedule` | Run now, then every Monday at 08:00 |

---

## Output Format

Each run writes `outputs/report_<YYYY-MM-DD>.json`. A single project entry looks like:

```json
{
  "project_id": 3,
  "project_name": "Alpha Redesign",
  "composite_score": 6.85,
  "dimensions": {
    "completion": 6.0,
    "velocity": 8.0,
    "eod": 8.0,
    "team_size": 6.0,
    "deadline": 6.0
  },
  "raw_metrics": {
    "completion_pct": 63.2,
    "velocity_pct": 79.5,
    "eod_consistency": 88.1,
    "team_size": 5,
    "deadline": "2026-06-30",
    "days_to_deadline": 55
  },
  "project_status": "in_progress",
  "trend": "UP",
  "score_delta": 0.72,
  "alert": {
    "level": "OK",
    "triggered": false,
    "hints": []
  },
  "member_eod": [
    {
      "member": "Jane Smith",
      "submitted": 18,
      "total": 20,
      "rate_pct": 90.0,
      "missed_dates": null
    }
  ],
  "task_breakdown": [
    {
      "member": "Jane Smith",
      "total_tasks": 12,
      "done": 8,
      "in_progress": 3,
      "avg_days_to_complete": 4.2
    }
  ]
}
```

---

## Customisation Guide

### Change Scoring Weights

Edit `config/rules.json` → `"weights"`. Ensure values sum to `1.0`:

```json
"weights": {
  "milestone": 0.40,
  "velocity":  0.30,
  "eod":       0.10,
  "team_size": 0.05,
  "deadline":  0.15
}
```

### Adjust Alert Thresholds

Make the WARNING threshold stricter — trigger at 7.0 instead of 6.0:

```json
"alert_thresholds": {
  "critical": 4.0,
  "warning":  7.0
}
```

### Retune a Scoring Band

To award a score of `5` (instead of `4`) for completion between 40–59%:

```json
{ "min": 40, "max": 59, "score": 5 }
```

### Change the Velocity Window

In `agent/ingestion.py`, `get_task_velocity` defaults to `last_n_weeks=4`. Change the default:

```python
def get_task_velocity(project_id: int, last_n_weeks: int = 8) -> float:
```

### Change the EOD Window

In `agent/ingestion.py`, `get_eod_consistency` defaults to `last_n_days=20`. Adjust similarly.

### Change the Trend Threshold

In `agent/trend.py`:

```python
DELTA_THRESHOLD = 1.0   # only flag UP/DOWN for changes >= 1 point
```

### Use a Different Database

Change `DB_PATH` in `agent/db.py` to point to your production ERP database. The agent needs only `SELECT` privileges on the four tables described in [Database Schema](#database-schema).

---

## Module Reference

### `main.py`

Entry point. Parses CLI arguments, auto-initialises the database on first run, and orchestrates the five-step pipeline. Also contains the `schedule_agent()` loop for the `--schedule` mode.

### `init_db.py`

Drops and recreates `data/erp.db` by executing `seed_expanded.sql`. Used for development resets and on first run when no database exists. Can be run standalone: `python init_db.py`.

### `agent/db.py`

Thin SQLite wrapper. Provides `get_connection()` (returns a connection with `row_factory = sqlite3.Row`) and `query(sql, params)` (executes a query and returns a list of dicts). All other modules use this wrapper — no direct `sqlite3` calls elsewhere.

### `agent/ingestion.py`

Queries all four ERP tables to produce a list of metric dictionaries, one per project. Each dictionary contains four scored metrics (`team_size`, `completion_pct`, `velocity_pct`, `eod_consistency`), a derived `project_status`, and two detail panels (`member_eod`, `task_breakdown`). The main entry point is `ingest_all()`.

### `agent/scoring.py`

Loads `config/rules.json` and converts raw metric values to 1–10 dimension scores via band lookup using `_band_score()`. Computes the weighted composite score and clamps to [1.0, 10.0]. Pure functions — no database access. Entry points are `score_project(metrics, rules)` and `score_all(records)`.

### `agent/trend.py`

Loads `outputs/history.json`, computes score delta per project, and attaches a `trend` label and `score_delta` to each record. Saves a new history snapshot at the end of every run via `save_history()`. Entry points are `annotate_trends(scored)` and `save_history(scored)`.

### `agent/alerts.py`

Classifies each project as `OK`, `WARNING`, or `CRITICAL` based on composite score thresholds loaded from `rules.json`. Generates a list of human-readable hint strings via `_build_hints()` explaining why an alert was triggered, including naming specific members with low EOD rates. Entry point is `annotate_alerts(scored)`.

### `agent/reporter.py`

Renders the terminal dashboard and writes the dated JSON report to `outputs/`. Receives the fully-annotated scored list from the pipeline and handles all display formatting. All display logic is isolated here — the rest of the agent only prints simple log lines via `main.py`.