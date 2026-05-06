"""agent/alerts.py – threshold-based alert classification (v3)."""
import json
import os

RULES_PATH = os.path.join(os.path.dirname(__file__), "..", "config", "rules.json")


def load_thresholds() -> dict:
    with open(RULES_PATH) as fh:
        rules = json.load(fh)
    return rules.get("alert_thresholds", {"critical": 4.0, "warning": 6.0})


def classify_alert(score: float, thresholds: dict) -> str:
    if score <= thresholds["critical"]:
        return "CRITICAL"
    if score <= thresholds["warning"]:
        return "WARNING"
    return "OK"


def _build_hints(scored: dict) -> list[str]:
    hints = []
    dims = scored.get("dimensions", {})
    raw  = scored.get("raw_metrics", {})

    if dims.get("completion", 10) < 5:
        hints.append(f"Low task completion ({raw.get('completion_pct', '?')}%)")
    if dims.get("velocity", 10) < 5:
        hints.append(f"Low task velocity ({raw.get('velocity_pct', '?')}%)")
    if dims.get("eod", 10) < 5:
        hints.append(f"Poor EOD consistency ({raw.get('eod_consistency', '?')}%)")

    if dims.get("deadline", 10) <= 3:
        days = raw.get("days_to_deadline")
        if days is not None and days < 0:
            hints.append(f"OVERDUE by {abs(days)} day{'s' if abs(days) != 1 else ''}")
        elif days == 0:
            hints.append("Deadline is TODAY")
        elif days is not None:
            hints.append(f"Deadline risk ({days} day{'s' if days != 1 else ''} left)")
        else:
            hints.append("Deadline risk")

    if dims.get("team_size", 10) < 5:
        hints.append(f"Small team ({raw.get('team_size', '?')} members)")

    # ── per-member EOD hint ───────────────────────────────────────────────────
    worst_members = [
        m for m in scored.get("member_eod", [])
        if (m.get("rate_pct") or 0) < 60
    ]
    if worst_members:
        names = ", ".join(m["member"] for m in worst_members[:3])
        hints.append(f"Low EOD rate: {names}")

    return hints


def annotate_alerts(scored: list[dict]) -> list[dict]:
    thresholds = load_thresholds()
    for s in scored:
        level = classify_alert(s["composite_score"], thresholds)
        s["alert"] = {
            "level":     level,
            "triggered": level != "OK",
            "hints":     _build_hints(s),
        }
    return scored
