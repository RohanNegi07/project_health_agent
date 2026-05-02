"""agent/scoring.py – configurable rule-based scoring 1-10"""
import json
import os
from datetime import date

RULES_PATH = os.path.join(os.path.dirname(__file__), "..", "config", "rules.json")


def load_rules() -> dict:
    with open(RULES_PATH) as fh:
        return json.load(fh)


def _band_score(value: float, bands: list[dict]) -> float:
    """
    bands: list of {min, max, score} dicts – first match wins.
    value is tested against each band's [min, max] inclusive range.
    """
    for band in bands:
        lo = band.get("min", float("-inf"))
        hi = band.get("max", float("inf"))
        if lo <= value <= hi:
            return float(band["score"])
    return 1.0  # fallback worst score


def _deadline_days(deadline_str: str | None) -> int | None:
    if not deadline_str:
        return None
    try:
        dl = date.fromisoformat(deadline_str)
        return (dl - date.today()).days
    except ValueError:
        return None


def score_project(metrics: dict, rules: dict | None = None) -> dict:
    if rules is None:
        rules = load_rules()

    # ── Dimension scores ──────────────────────────────────────────────────────
    milestone_score  = _band_score(metrics["milestone_pct"],   rules["milestone_bands"])
    velocity_score   = _band_score(metrics["velocity_pct"],    rules["velocity_bands"])
    eod_score        = _band_score(metrics["eod_consistency"],  rules["eod_bands"])
    team_score       = _band_score(metrics["team_size"],        rules["team_size_bands"])

    days_left = _deadline_days(metrics.get("deadline"))
    deadline_score = (
        _band_score(days_left, rules["deadline_bands"])
        if days_left is not None
        else 5.0          # neutral if no deadline
    )

    # ── Weighted composite ────────────────────────────────────────────────────
    w = rules["weights"]
    composite = (
        w["milestone"]  * milestone_score  +
        w["velocity"]   * velocity_score   +
        w["eod"]        * eod_score        +
        w["team_size"]  * team_score       +
        w["deadline"]   * deadline_score
    )
    composite = round(min(10.0, max(1.0, composite)), 2)

    return {
        "project_id":       metrics["project_id"],
        "project_name":     metrics["project_name"],
        "composite_score":  composite,
        "dimensions": {
            "milestone":  round(milestone_score, 2),
            "velocity":   round(velocity_score, 2),
            "eod":        round(eod_score, 2),
            "team_size":  round(team_score, 2),
            "deadline":   round(deadline_score, 2),
        },
        "raw_metrics": {
            "milestone_pct":   metrics["milestone_pct"],
            "velocity_pct":    metrics["velocity_pct"],
            "eod_consistency": metrics["eod_consistency"],
            "team_size":       metrics["team_size"],
            "deadline":        metrics.get("deadline"),
            "days_to_deadline": days_left,
        },
    }


def score_all(records: list[dict]) -> list[dict]:
    rules = load_rules()
    return [score_project(r, rules) for r in records]
