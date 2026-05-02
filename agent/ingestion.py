"""agent/ingestion.py – pull raw metrics from ERP (SQLite)"""
from .db import query


def get_all_projects() -> list[dict]:
    return query("SELECT * FROM projects ORDER BY id")


def get_milestone_completion(project_id: int) -> float:
    """Returns average milestone completion % for a project (0-100)."""
    rows = query(
        "SELECT AVG(completion_pct) AS avg_pct FROM milestones WHERE project_id = ?",
        (project_id,),
    )
    val = rows[0]["avg_pct"] if rows else 0
    return round(float(val or 0), 2)


def get_task_velocity(project_id: int, last_n_weeks: int = 4) -> float:
    """Returns average weekly velocity ratio (completed/planned) over last N weeks."""
    rows = query(
        """
        SELECT tasks_completed, tasks_planned
        FROM   task_velocity
        WHERE  project_id = ?
        ORDER  BY week_ending DESC
        LIMIT  ?
        """,
        (project_id, last_n_weeks),
    )
    if not rows:
        return 0.0
    ratios = [
        r["tasks_completed"] / r["tasks_planned"]
        for r in rows
        if r["tasks_planned"] > 0
    ]
    return round(sum(ratios) / len(ratios) * 100, 2) if ratios else 0.0


def get_eod_consistency(project_id: int, last_n_days: int = 20) -> float:
    """Returns EOD submission rate % over last N working days."""
    rows = query(
        """
        SELECT submitted
        FROM   eod_logs
        WHERE  project_id = ?
        ORDER  BY log_date DESC
        LIMIT  ?
        """,
        (project_id, last_n_days),
    )
    if not rows:
        return 0.0
    rate = sum(r["submitted"] for r in rows) / len(rows) * 100
    return round(rate, 2)


def get_team_size(project_id: int) -> int:
    rows = query("SELECT team_size FROM projects WHERE id = ?", (project_id,))
    return int(rows[0]["team_size"]) if rows else 0


def get_deadline(project_id: int) -> str | None:
    rows = query("SELECT deadline FROM projects WHERE id = ?", (project_id,))
    return rows[0]["deadline"] if rows else None


def ingest_all() -> list[dict]:
    """Return full metrics dict for every project."""
    projects = get_all_projects()
    records = []
    for p in projects:
        pid = p["id"]
        records.append(
            {
                "project_id":        pid,
                "project_name":      p["name"],
                "team_size":         get_team_size(pid),
                "deadline":          get_deadline(pid),
                "milestone_pct":     get_milestone_completion(pid),
                "velocity_pct":      get_task_velocity(pid),
                "eod_consistency":   get_eod_consistency(pid),
            }
        )
    return records
