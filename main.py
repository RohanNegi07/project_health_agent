"""
main.py – Project Health Scoring Agent entry point

Usage:
  python main.py                # run once
  python main.py --reinit-db   # drop & recreate DB, then run
  python main.py --schedule    # run now + every Monday at 08:00
"""
import argparse
import os
import sys

# ── ensure project root is importable ────────────────────────────────────────
ROOT = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ROOT)

from init_db import init_db
from agent.ingestion import ingest_all
from agent.scoring   import score_all
from agent.trend     import annotate_trends, save_history
from agent.alerts    import annotate_alerts
from agent.reporter  import print_dashboard, write_json


def run_agent(reinit: bool = False) -> None:
    print("\n[agent] ── Starting Project Health Scoring Agent ──")

    if reinit:
        print("[agent] Re-initialising database …")
        init_db(verbose=True)
    else:
        # Auto-init if DB doesn't exist yet
        db_path = os.path.join(ROOT, "data", "erp.db")
        if not os.path.exists(db_path):
            print("[agent] Database not found – initialising …")
            init_db(verbose=True)

    print("[agent] Ingesting metrics from ERP …")
    records = ingest_all()
    print(f"[agent] {len(records)} project(s) ingested")

    print("[agent] Scoring projects …")
    scored = score_all(records)

    print("[agent] Annotating trends …")
    scored = annotate_trends(scored)

    print("[agent] Evaluating alerts …")
    scored = annotate_alerts(scored)

    print("[agent] Rendering terminal dashboard …")
    print_dashboard(scored)

    json_path = write_json(scored)
    print(f"[agent] JSON report written → {json_path}")

    save_history(scored)
    print("[agent] History snapshot saved for next run's trend analysis")
    print("[agent] ── Done ──\n")


def schedule_agent() -> None:
    try:
        import schedule
        import time
    except ImportError:
        print("[agent] 'schedule' library not found. Install: pip install schedule")
        sys.exit(1)

    print("[agent] Running immediately before entering schedule loop …")
    run_agent()

    schedule.every().monday.at("08:00").do(run_agent)
    print("[agent] Scheduled: every Monday at 08:00. Press Ctrl+C to stop.")

    while True:
        schedule.run_pending()
        time.sleep(60)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Project Health Scoring Agent")
    parser.add_argument(
        "--reinit-db",
        action="store_true",
        help="Drop and recreate the database before running",
    )
    parser.add_argument(
        "--schedule",
        action="store_true",
        help="Run now and then on schedule (every Monday 08:00)",
    )
    args = parser.parse_args()

    if args.schedule:
        schedule_agent()
    else:
        run_agent(reinit=args.reinit_db)
