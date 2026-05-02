"""agent/trend.py – compare current scores against last run's history"""
import json
import os

HISTORY_PATH = os.path.join(os.path.dirname(__file__), "..", "outputs", "history.json")

DELTA_THRESHOLD = 0.5   # minimum change to count as UP/DOWN


def load_history() -> dict:
    """Returns {project_id: composite_score} from last run, or {} if none."""
    if not os.path.exists(HISTORY_PATH):
        return {}
    try:
        with open(HISTORY_PATH) as fh:
            data = json.load(fh)
        return {str(entry["project_id"]): entry["composite_score"] for entry in data}
    except (json.JSONDecodeError, KeyError):
        return {}


def save_history(scored: list[dict]) -> None:
    os.makedirs(os.path.dirname(HISTORY_PATH), exist_ok=True)
    snapshot = [
        {"project_id": s["project_id"], "composite_score": s["composite_score"]}
        for s in scored
    ]
    with open(HISTORY_PATH, "w") as fh:
        json.dump(snapshot, fh, indent=2)


def annotate_trends(scored: list[dict]) -> list[dict]:
    history = load_history()
    for s in scored:
        prev = history.get(str(s["project_id"]))
        if prev is None:
            s["trend"] = "NEW"
            s["score_delta"] = None
        else:
            delta = round(s["composite_score"] - prev, 2)
            s["score_delta"] = delta
            if delta >= DELTA_THRESHOLD:
                s["trend"] = "UP"
            elif delta <= -DELTA_THRESHOLD:
                s["trend"] = "DOWN"
            else:
                s["trend"] = "STABLE"
    return scored
