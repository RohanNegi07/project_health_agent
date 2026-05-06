"""agent/ingestion.py – pull real metrics from v3 ERP schema.

v3 schema recap
───────────────
  projects  : id, name, deadline, created_at
  members   : id, project_id, name, role ('leader'|'member')
  tasks     : id, project_id, assigned_to, title, status, assigned_date, completed_date
  eod_logs  : id, project_id, member_id, task_id, log_date, submitted, note

What every metric now means (no manual numbers anywhere):
  team_size        → COUNT(members) WHERE role='member'  per project
  completion_pct   → % of tasks marked 'done'            per project
  velocity_pct     → avg weekly (done/assigned) ratio    per project, last 4 weeks
  eod_consistency  → avg per-member submission rate      per project, last 20 days
"""

from .db import query


# ── Helpers ───────────────────────────────────────────────────────────────────

def get_all_projects() -> list[dict]:
    return query("SELECT * FROM projects ORDER BY id")


def get_team_size(project_id: int) -> int:
    """Count of non-leader members on the project."""
    rows = query(
        "SELECT COUNT(*) AS n FROM members WHERE project_id = ? AND role = 'member'",
        (project_id,),
    )
    return int(rows[0]["n"]) if rows else 0


def get_deadline(project_id: int) -> str | None:
    rows = query("SELECT deadline FROM projects WHERE id = ?", (project_id,))
    return rows[0]["deadline"] if rows else None


# ── Core metrics ──────────────────────────────────────────────────────────────

def get_completion_pct(project_id: int) -> float:
    """
    % of tasks marked 'done' for this project.
    A task stays 'in_progress' until the leader marks it done.
    """
    rows = query(
        """
        SELECT
            COUNT(*)                                           AS total,
            SUM(CASE WHEN status = 'done' THEN 1 ELSE 0 END)  AS done
        FROM tasks
        WHERE project_id = ?
        """,
        (project_id,),
    )
    if not rows or not rows[0]["total"]:
        return 0.0
    total = rows[0]["total"]
    done  = rows[0]["done"] or 0
    return round(done / total * 100, 2)


def get_task_velocity(project_id: int, last_n_weeks: int = 4) -> float:
    """
    Weekly task velocity over the last N weeks.

    tasks_planned   per week = tasks assigned_date falls in that week
    tasks_completed per week = tasks completed_date falls in that week

    velocity_pct = avg( completed_in_week / planned_in_week ) * 100
    """
    rows = query(
        """
        WITH weeks AS (
            SELECT DISTINCT strftime('%Y-W%W', assigned_date) AS week
            FROM   tasks
            WHERE  project_id = ?
            ORDER  BY week DESC
            LIMIT  ?
        ),
        planned AS (
            SELECT strftime('%Y-W%W', assigned_date) AS week, COUNT(*) AS n
            FROM   tasks
            WHERE  project_id = ?
            GROUP  BY week
        ),
        completed AS (
            SELECT strftime('%Y-W%W', completed_date) AS week, COUNT(*) AS n
            FROM   tasks
            WHERE  project_id = ? AND status = 'done' AND completed_date IS NOT NULL
            GROUP  BY week
        )
        SELECT w.week,
               COALESCE(p.n, 0) AS planned,
               COALESCE(c.n, 0) AS completed
        FROM   weeks w
        LEFT JOIN planned   p ON p.week = w.week
        LEFT JOIN completed c ON c.week = w.week
        ORDER  BY w.week DESC
        """,
        (project_id, last_n_weeks, project_id, project_id),
    )
    if not rows:
        return 0.0
    ratios = [r["completed"] / r["planned"] for r in rows if r["planned"] > 0]
    return round(sum(ratios) / len(ratios) * 100, 2) if ratios else 0.0


def get_eod_consistency(project_id: int, last_n_days: int = 20) -> float:
    """
    EOD consistency = average per-member submission rate over the last N days.

    Step 1: for each member, compute their submission rate over the window.
    Step 2: average those member rates → project-level consistency.

    This means one absent member doesn't hide another member's perfect record.
    """
    rows = query(
        """
        SELECT member_id,
               AVG(submitted) AS member_rate
        FROM   eod_logs
        WHERE  project_id = ?
          AND  log_date IN (
                SELECT DISTINCT log_date
                FROM   eod_logs
                WHERE  project_id = ?
                ORDER  BY log_date DESC
                LIMIT  ?
               )
        GROUP  BY member_id
        """,
        (project_id, project_id, last_n_days),
    )
    if not rows:
        return 0.0
    avg_rate = sum(r["member_rate"] for r in rows) / len(rows)
    return round(avg_rate * 100, 2)


def get_member_eod_breakdown(project_id: int, last_n_days: int = 20) -> list[dict]:
    """Per-member EOD stats for the dashboard detail panel."""
    rows = query(
        """
        SELECT m.name                               AS member,
               SUM(e.submitted)                    AS submitted,
               COUNT(*)                            AS total,
               ROUND(AVG(e.submitted) * 100, 1)   AS rate_pct,
               GROUP_CONCAT(
                   CASE WHEN e.submitted = 0 THEN e.log_date END, ', '
               )                                   AS missed_dates
        FROM   eod_logs e
        JOIN   members  m ON m.id = e.member_id
        WHERE  e.project_id = ?
          AND  e.log_date IN (
                SELECT DISTINCT log_date
                FROM   eod_logs
                WHERE  project_id = ?
                ORDER  BY log_date DESC
                LIMIT  ?
               )
        GROUP  BY e.member_id
        ORDER  BY rate_pct ASC
        """,
        (project_id, project_id, last_n_days),
    )
    return [dict(r) for r in rows]


def get_project_status(project_id: int, deadline: str | None) -> str:
    """
    Derive overall project status from tasks + deadline.

    Rules (in priority order):
      'completed'   → every task is 'done'
      'overdue'     → deadline has passed AND not all tasks done
      'in_progress' → tasks still open, deadline not yet passed
      'not_started' → zero tasks assigned yet
    """
    from datetime import date
    rows = query(
        """
        SELECT COUNT(*) AS total,
               SUM(CASE WHEN status='done' THEN 1 ELSE 0 END) AS done
        FROM tasks WHERE project_id = ?
        """,
        (project_id,),
    )
    if not rows or not rows[0]["total"]:
        return "not_started"
    total = rows[0]["total"]
    done  = rows[0]["done"] or 0
    if done == total:
        return "completed"
    if deadline:
        try:
            if date.fromisoformat(deadline) < date.today():
                return "overdue"
        except ValueError:
            pass
    return "in_progress"


def get_task_breakdown(project_id: int) -> list[dict]:
    """Per-member task stats for the dashboard detail panel."""
    rows = query(
        """
        SELECT m.name                                            AS member,
               COUNT(*)                                         AS total_tasks,
               SUM(CASE WHEN t.status='done' THEN 1 ELSE 0 END) AS done,
               SUM(CASE WHEN t.status='in_progress' THEN 1 ELSE 0 END) AS in_progress,
               ROUND(AVG(
                   CASE WHEN t.status='done' AND t.completed_date IS NOT NULL
                        THEN julianday(t.completed_date) - julianday(t.assigned_date)
                   END
               ), 1)                                            AS avg_days_to_complete
        FROM   tasks   t
        JOIN   members m ON m.id = t.assigned_to
        WHERE  t.project_id = ?
        GROUP  BY t.assigned_to
        ORDER  BY m.name
        """,
        (project_id,),
    )
    return [dict(r) for r in rows]


# ── Main ingest ───────────────────────────────────────────────────────────────

def ingest_all() -> list[dict]:
    """Return full metrics dict for every project."""
    projects = get_all_projects()
    records  = []
    for p in projects:
        pid = p["id"]
        records.append(
            {
                "project_id":      pid,
                "project_name":    p["name"],
                "deadline":        p["deadline"],
                "created_at":      p["created_at"],
                # ── scored metrics ──
                "team_size":       get_team_size(pid),
                "completion_pct":  get_completion_pct(pid),
                "velocity_pct":    get_task_velocity(pid),
                "eod_consistency": get_eod_consistency(pid),
                # ── project-level status (completed/overdue/in_progress/not_started) ──
                "project_status":  get_project_status(pid, p["deadline"]),
                # ── detail panels (shown in dashboard, not scored) ──
                "member_eod":      get_member_eod_breakdown(pid),
                "task_breakdown":  get_task_breakdown(pid),
            }
        )
    return records
