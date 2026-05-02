"""init_db.py – drop & recreate erp.db from seed_expanded.sql"""
import sqlite3
import os

DB_PATH  = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data", "erp.db")
SQL_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "seed_expanded.sql")


def init_db(verbose: bool = True) -> None:
    os.makedirs(os.path.dirname(DB_PATH), exist_ok=True)

    if os.path.exists(DB_PATH):
        os.remove(DB_PATH)
        if verbose:
            print("  [init_db] removed old erp.db")

    with open(SQL_FILE, "r") as fh:
        sql = fh.read()

    conn = sqlite3.connect(DB_PATH)
    conn.executescript(sql)   # executescript handles multiple statements + commits
    conn.close()

    # Count rows as sanity check
    conn2 = sqlite3.connect(DB_PATH)
    n_projects = conn2.execute("SELECT COUNT(*) FROM projects").fetchone()[0]
    conn2.close()

    if verbose:
        print(f"  [init_db] erp.db created — {n_projects} project(s) seeded")


if __name__ == "__main__":
    init_db()
