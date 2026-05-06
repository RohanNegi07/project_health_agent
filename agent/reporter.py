"""agent/reporter.py – rich terminal dashboard + JSON writer (v3).

New sections vs v2:
  • Per-member EOD breakdown  (submitted / total / rate% / missed dates)
  • Per-member Task breakdown (total / done / in-progress / avg days)
"""
import json
import os
from datetime import date

OUTPUTS_DIR = os.path.join(os.path.dirname(__file__), "..", "outputs")

RESET   = "\033[0m";  BOLD    = "\033[1m";  DIM  = "\033[2m"
RED     = "\033[91m"; YELLOW  = "\033[93m"; GREEN   = "\033[92m"
CYAN    = "\033[96m"; WHITE   = "\033[97m"; MAGENTA = "\033[95m"


def _deadline_status(days_left):
    if days_left is None:
        return "⬜", "No Deadline", DIM
    if days_left < 0:
        return "🔴", f"OVERDUE by {abs(days_left)}d", RED
    if days_left == 0:
        return "🔴", "DUE TODAY", RED
    if days_left <= 7:
        return "🟠", f"Due in {days_left}d", RED
    if days_left <= 14:
        return "🟡", f"Due in {days_left}d", YELLOW
    if days_left <= 30:
        return "🟡", f"Due in {days_left}d", YELLOW
    return "🟢", f"Due in {days_left}d", GREEN


def _score_color(score):
    if score >= 7.5: return GREEN
    if score >= 6.0: return CYAN
    if score >= 4.0: return YELLOW
    return RED


def _alert_color(level):
    return {"CRITICAL": RED, "WARNING": YELLOW, "OK": GREEN}.get(level, WHITE)


def _trend_symbol(trend):
    return {"UP": "↑", "DOWN": "↓", "STABLE": "→", "NEW": "★"}.get(trend, "?")


def _eod_rate_color(rate):
    if rate >= 90: return GREEN
    if rate >= 70: return CYAN
    if rate >= 50: return YELLOW
    return RED


# ── Main dashboard ────────────────────────────────────────────────────────────

def print_dashboard(results: list[dict]) -> None:
    today = date.today().isoformat()
    W = 84

    def hr(ch="═"): print(f"{BOLD}{WHITE}{ch * W}{RESET}")
    def section(title): print(f"\n{BOLD}{WHITE}  {title}{RESET}")

    hr(); print(f"{BOLD}{CYAN}  PROJECT HEALTH REPORT  ·  {today}{RESET}"); hr()

    # ── 0. Project status summary ─────────────────────────────────────────────
    completed   = [r for r in results if r.get("project_status") == "completed"]
    overdue     = [r for r in results if r.get("project_status") == "overdue"]
    in_progress = [r for r in results if r.get("project_status") == "in_progress"]
    not_started = [r for r in results if r.get("project_status") == "not_started"]

    total = len(results)
    print()
    print(
        f"  {BOLD}Projects:{RESET}  {total} total  │"
        f"  {GREEN}✔ {len(completed)} completed{RESET}  │"
        f"  {CYAN}● {len(in_progress)} in progress{RESET}  │"
        f"  {RED}⚠ {len(overdue)} overdue{RESET}"
        + (f"  │  {DIM}○ {len(not_started)} not started{RESET}" if not_started else "")
    )

    # per-status project names
    if completed:
        names = ", ".join(r["project_name"] for r in completed)
        print(f"  {DIM}  Completed   : {names}{RESET}")
    if overdue:
        names = ", ".join(r["project_name"] for r in overdue)
        print(f"  {RED}  Overdue     : {names}{RESET}")
    if in_progress:
        names = ", ".join(r["project_name"] for r in in_progress)
        print(f"  {DIM}  In progress : {names}{RESET}")
    if not_started:
        names = ", ".join(r["project_name"] for r in not_started)
        print(f"  {DIM}  Not started : {names}{RESET}")
    print()

    # ── 1. Summary scoreboard ─────────────────────────────────────────────────
    hdr = f"  {'Project':<26} {'Score':>6}  {'Trend':>7}  {'Status':<13} {'Alert':<10}  Key Issues"
    print(f"{BOLD}{WHITE}{hdr}{RESET}")
    print(f"{DIM}  {'-' * 78}{RESET}")

    STATUS_STYLE = {
        "completed":   (GREEN,  "● Completed"),
        "overdue":     (RED,    "⚠ Overdue"),
        "in_progress": (CYAN,   "○ In progress"),
        "not_started": (DIM,    "○ Not started"),
    }

    for r in sorted(results, key=lambda x: x["composite_score"], reverse=True):
        name   = r["project_name"][:25]
        score  = r["composite_score"]
        trend  = r.get("trend", "?")
        delta  = r.get("score_delta")
        level  = r["alert"]["level"]
        hints  = "; ".join(r["alert"]["hints"]) if r["alert"]["hints"] else "—"
        pstat  = r.get("project_status", "in_progress")
        sc_col, sc_lbl = STATUS_STYLE.get(pstat, (DIM, pstat))

        sc = _score_color(score); ac = _alert_color(level)
        ts = _trend_symbol(trend)
        ds = f"({delta:+.1f})" if delta is not None else "     "

        print(
            f"  {WHITE}{name:<26}{RESET}"
            f" {sc}{BOLD}{score:>5.1f}{RESET}"
            f"  {sc}{ts} {ds:<7}{RESET}"
            f"  {sc_col}{sc_lbl:<13}{RESET}"
            f"  {ac}{level:<10}{RESET}"
            f"  {DIM}{hints}{RESET}"
        )
    hr()

    # ── 2. Dimension breakdown ────────────────────────────────────────────────
    section("DIMENSION BREAKDOWN")
    print(f"{DIM}  {'Project':<26} {'Complt':>6} {'Veloc':>6} {'EOD':>6} {'Team':>6} {'Deadl':>6}{RESET}")
    print(f"{DIM}  {'-' * 62}{RESET}")
    for r in sorted(results, key=lambda x: x["composite_score"], reverse=True):
        d = r["dimensions"]
        print(
            f"  {r['project_name'][:25]:<26}"
            f" {d['completion']:>6.1f}"
            f" {d['velocity']:>6.1f}"
            f" {d['eod']:>6.1f}"
            f" {d['team_size']:>6.1f}"
            f" {d['deadline']:>6.1f}"
        )

    # ── 3. Deadline status ────────────────────────────────────────────────────
    section("DEADLINE STATUS")
    print(f"{DIM}  {'Project':<26} {'Deadline':<12} {'Status':<24} {'Days':>6}{RESET}")
    print(f"{DIM}  {'-' * 72}{RESET}")
    any_overdue = False
    for r in sorted(results, key=lambda x: x["composite_score"], reverse=True):
        rm  = r["raw_metrics"]
        dl  = rm.get("days_to_deadline")
        dld = rm.get("deadline") or "N/A"
        ind, lbl, col = _deadline_status(dl)
        if dl is not None and dl < 0:
            any_overdue = True
        print(
            f"  {r['project_name'][:25]:<26}"
            f" {dld:<12}"
            f" {col}{BOLD}{ind} {lbl:<21}{RESET}"
            f" {col}{str(dl) if dl is not None else 'N/A':>6}{RESET}"
        )
    if any_overdue:
        print(f"\n  {RED}{BOLD}⚠  One or more projects are OVERDUE!{RESET}")

    # ── 4. Raw metrics ────────────────────────────────────────────────────────
    section("RAW METRICS")
    print(f"{DIM}  {'Project':<26} {'Done%':>6} {'Vel%':>6} {'EOD%':>6} {'Team':>5} {'Deadline':<12} {'Days':>6}{RESET}")
    print(f"{DIM}  {'-' * 74}{RESET}")
    for r in sorted(results, key=lambda x: x["composite_score"], reverse=True):
        rm  = r["raw_metrics"]
        dl  = rm.get("days_to_deadline")
        dld = rm.get("deadline") or "N/A"
        _, _, col = _deadline_status(dl)
        print(
            f"  {r['project_name'][:25]:<26}"
            f" {rm['completion_pct']:>6.1f}"
            f" {rm['velocity_pct']:>6.1f}"
            f" {rm['eod_consistency']:>6.1f}"
            f" {rm['team_size']:>5}"
            f" {dld:<12}"
            f" {col}{str(dl) if dl is not None else 'N/A':>6}{RESET}"
        )

    # ── 5. Per-member EOD breakdown ───────────────────────────────────────────
    section("PER-MEMBER EOD CONSISTENCY  (last 20 working days)")
    for r in sorted(results, key=lambda x: x["composite_score"], reverse=True):
        members = r.get("member_eod", [])
        if not members:
            continue
        pname = r["project_name"]
        print(f"\n  {BOLD}{MAGENTA}{pname}{RESET}")
        print(f"  {DIM}  {'Member':<14} {'Submitted':>9} {'Total':>6} {'Rate%':>7}  Missed dates{RESET}")
        for m in members:
            rate  = m.get("rate_pct") or 0
            col   = _eod_rate_color(rate)
            missed = m.get("missed_dates") or "—"
            print(
                f"    {m['member']:<14}"
                f" {int(m.get('submitted') or 0):>9}"
                f" {int(m.get('total') or 0):>6}"
                f" {col}{rate:>7.1f}%{RESET}"
                f"  {DIM}{missed}{RESET}"
            )

    # ── 6. Per-member Task breakdown ──────────────────────────────────────────
    section("PER-MEMBER TASK BREAKDOWN")
    for r in sorted(results, key=lambda x: x["composite_score"], reverse=True):
        tasks = r.get("task_breakdown", [])
        if not tasks:
            continue
        pname = r["project_name"]
        print(f"\n  {BOLD}{MAGENTA}{pname}{RESET}")
        print(f"  {DIM}  {'Member':<14} {'Total':>6} {'Done':>6} {'In-Prog':>8} {'AvgDays':>8}{RESET}")
        for m in tasks:
            done = int(m.get("done") or 0)
            total = int(m.get("total_tasks") or 0)
            col = GREEN if total > 0 and done == total else (YELLOW if done > 0 else RED)
            avg_d = m.get("avg_days_to_complete")
            avg_str = f"{avg_d:.1f}d" if avg_d is not None else "  —"
            print(
                f"    {m['member']:<14}"
                f" {total:>6}"
                f" {col}{done:>6}{RESET}"
                f" {int(m.get('in_progress') or 0):>8}"
                f" {avg_str:>8}"
            )

    print()
    hr()


def write_json(results: list[dict]) -> str:
    os.makedirs(OUTPUTS_DIR, exist_ok=True)
    today    = date.today().isoformat()
    path     = os.path.join(OUTPUTS_DIR, f"report_{today}.json")
    output   = {
        "generated_at":     today,
        "total_projects":   len(results),
        "alerts_triggered": sum(1 for r in results if r["alert"]["triggered"]),
        "status_summary": {
            "completed":   sum(1 for r in results if r.get("project_status") == "completed"),
            "in_progress": sum(1 for r in results if r.get("project_status") == "in_progress"),
            "overdue":     sum(1 for r in results if r.get("project_status") == "overdue"),
            "not_started": sum(1 for r in results if r.get("project_status") == "not_started"),
        },
        "projects":         results,
    }
    with open(path, "w") as fh:
        json.dump(output, fh, indent=2)
    return path
