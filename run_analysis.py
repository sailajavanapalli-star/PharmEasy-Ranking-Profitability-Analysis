"""Run every query in analysis_queries.sql against pharmeasy.db.

Usage (from the project folder, after build_db.py has created pharmeasy.db):
    python run_analysis.py

Prints each result and saves it to outputs/<query_name>.csv
(these CSVs can also be loaded into Power BI or Excel).
"""
import os
import sqlite3
import sys

import pandas as pd

HERE = os.path.dirname(os.path.abspath(__file__))
DB_PATH = os.path.join(HERE, "pharmeasy.db")
SQL_PATH = os.path.join(HERE, "analysis_queries.sql")
OUT_DIR = os.path.join(HERE, "outputs")


def load_queries(path):
    """Split the .sql file on '-- name: <name>' markers."""
    queries, name, lines = {}, None, []
    with open(path, encoding="utf-8") as f:
        for line in f:
            if line.strip().startswith("-- name:"):
                if name:
                    queries[name] = "".join(lines).strip()
                name, lines = line.split(":", 1)[1].strip(), []
            elif name:
                lines.append(line)
    if name:
        queries[name] = "".join(lines).strip()
    return queries


def main():
    if not os.path.exists(DB_PATH):
        sys.exit(f"pharmeasy.db not found at {DB_PATH}. Run build_db.py first.")
    os.makedirs(OUT_DIR, exist_ok=True)
    con = sqlite3.connect(DB_PATH)
    pd.set_option("display.width", 200)
    pd.set_option("display.max_columns", 20)
    for name, sql in load_queries(SQL_PATH).items():
        df = pd.read_sql_query(sql, con)
        df.to_csv(os.path.join(OUT_DIR, f"{name}.csv"), index=False)
        print(f"\n=== {name}  ({len(df)} rows) ===")
        print(df.to_string(index=False))
    con.close()
    print(f"\nAll results saved in {OUT_DIR}")


if __name__ == "__main__":
    main()
