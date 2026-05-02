"""agent/reporter.py – rich terminal dashboard + JSON writer"""
import json
import os
from datetime import date

OUTPUTS_DIR = os.path.join(os.path.dirname(__file__), "..", "outputs")

# ── ANSI colour helpers ────────────────────────────────────────────────────────
RESET  = "\033[0m"
BOLD   = "\033[1m"
RED    = "\033[91m"
YELLOW = "\033[93m"
GREEN  = "\033[92m"
CYAN   = "\033[96m"
WHITE  = "\033[97m"
DIM    = "\033[2m"


def _score_color(score: float) -> str:
    if score >= 7.5:
        return GREEN
    if score >= 6.0:
        return CYAN
    if score >= 4.0:
        return YELLOW
    return RED


def _alert_color(level: str) -> str:
    return {"CRITICAL": RED, "WARNING": YELLOW, "OK": GREEN}.get(level, WHITE)


def _trend_symbol(trend: str) -> str:
    return {"UP": "↑", "DOWN": "↓", "STABLE": "→", "NEW": "★"}.get(trend, "?")


def print_dashboard(results: list[dict]) -> None:
    today = date.today().isoformat()
    print()
    print(f"{BOLD}{WHITE}{'═' * 80}{RESET}")
    print(f"{BOLD}{CYAN}  PROJECT HEALTH REPORT  ·  {today}{RESET}")
    print(f"{BOLD}{WHITE}{'═' * 80}{RESET}")

    header = (
        f"  {'Project':<26} {'Score':>6}  {'Trend':>6}  "
        f"{'Alert':<10}  {'Key Issues'}"
    )
    print(f"{BOLD}{WHITE}{header}{RESET}")
    print(f"{DIM}  {'-' * 76}{RESET}")

    for r in sorted(results, key=lambda x: x["composite_score"], reverse=True):
        name    = r["project_name"][:25]
        score   = r["composite_score"]
        trend   = r.get("trend", "?")
        delta   = r.get("score_delta")
        alert   = r["alert"]
        level   = alert["level"]
        hints   = "; ".join(alert["hints"]) if alert["hints"] else "—"

        sc = _score_color(score)
        ac = _alert_color(level)
        ts = _trend_symbol(trend)

        delta_str = f"({delta:+.1f})" if delta is not None else "     "

        print(
            f"  {WHITE}{name:<26}{RESET}"
            f" {sc}{BOLD}{score:>5.1f}{RESET}"
            f"  {sc}{ts} {delta_str:<7}{RESET}"
            f"  {ac}{level:<10}{RESET}"
            f"  {DIM}{hints}{RESET}"
        )

    print(f"{BOLD}{WHITE}{'═' * 80}{RESET}")

    # Dimension breakdown
    print(f"\n{BOLD}{WHITE}  DIMENSION BREAKDOWN{RESET}")
    print(f"{DIM}  {'Project':<26} {'Milest':>6} {'Veloc':>6} {'EOD':>6} {'Team':>6} {'Deadl':>6}{RESET}")
    print(f"{DIM}  {'-' * 60}{RESET}")
    for r in sorted(results, key=lambda x: x["composite_score"], reverse=True):
        d = r["dimensions"]
        print(
            f"  {r['project_name'][:25]:<26}"
            f" {d['milestone']:>6.1f}"
            f" {d['velocity']:>6.1f}"
            f" {d['eod']:>6.1f}"
            f" {d['team_size']:>6.1f}"
            f" {d['deadline']:>6.1f}"
        )

    print(f"\n{BOLD}{WHITE}  RAW METRICS{RESET}")
    print(f"{DIM}  {'Project':<26} {'M%':>6} {'V%':>6} {'EOD%':>6} {'Team':>5} {'DaysLeft':>9}{RESET}")
    print(f"{DIM}  {'-' * 64}{RESET}")
    for r in sorted(results, key=lambda x: x["composite_score"], reverse=True):
        rm = r["raw_metrics"]
        dl = rm.get("days_to_deadline")
        print(
            f"  {r['project_name'][:25]:<26}"
            f" {rm['milestone_pct']:>6.1f}"
            f" {rm['velocity_pct']:>6.1f}"
            f" {rm['eod_consistency']:>6.1f}"
            f" {rm['team_size']:>5}"
            f" {str(dl) if dl is not None else 'N/A':>9}"
        )
    print()


def write_json(results: list[dict]) -> str:
    os.makedirs(OUTPUTS_DIR, exist_ok=True)
    today    = date.today().isoformat()
    filename = f"report_{today}.json"
    path     = os.path.join(OUTPUTS_DIR, filename)
    output   = {
        "generated_at":    today,
        "total_projects":  len(results),
        "alerts_triggered": sum(1 for r in results if r["alert"]["triggered"]),
        "projects":        results,
    }
    with open(path, "w") as fh:
        json.dump(output, fh, indent=2)
    return path
