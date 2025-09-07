#!/usr/bin/env python3
import json
import os
import sys
from datetime import datetime, timezone

import psycopg2
import psycopg2.extras


def read_dbt_run_results(path: str) -> dict:
    if not os.path.exists(path):
        return {"tool": "dbt", "status": "missing", "passed": 0, "failed": 0, "warn": 0, "details": {}}
    with open(path, "r", encoding="utf-8") as f:
        data = json.load(f)
    results = data.get("results", [])
    passed = sum(1 for r in results if r.get("status") == "pass")
    failed = sum(1 for r in results if r.get("status") == "fail")
    warn = sum(1 for r in results if r.get("status") == "warn")
    status = "pass" if failed == 0 else "fail"
    return {
        "tool": "dbt",
        "status": status,
        "passed": passed,
        "failed": failed,
        "warn": warn,
        "details": data,
    }


def read_soda_logs(log_path: str) -> dict:
    if not os.path.exists(log_path):
        return {"tool": "soda", "status": "missing", "passed": 0, "failed": 0, "warn": 0, "details": {}}
    try:
        with open(log_path, "r", encoding="utf-8", errors="ignore") as f:
            content = f.read()
        # Naive parsing: count keywords in log
        failed = content.lower().count("fail")
        passed = content.lower().count("pass")
        warn = content.lower().count("warn")
        status = "pass" if failed == 0 else "fail"
        return {
            "tool": "soda",
            "status": status,
            "passed": passed,
            "failed": failed,
            "warn": warn,
            "details": {"log_path": log_path},
        }
    except Exception as e:
        return {"tool": "soda", "status": "error", "passed": 0, "failed": 0, "warn": 0, "details": {"error": str(e)}}


def get_conn():
    conn = psycopg2.connect(
        host=os.getenv("PGHOST", "localhost"),
        port=int(os.getenv("PGPORT", "5432")),
        dbname=os.getenv("PGDATABASE"),
        user=os.getenv("PGUSER"),
        password=os.getenv("PGPASSWORD"),
    )
    conn.autocommit = True
    return conn


def ensure_table(conn):
    with conn.cursor() as cur:
        cur.execute(
            """
            create table if not exists monitoring_validation_results (
                id bigserial primary key,
                tool text not null,
                run_at timestamptz not null,
                status text not null,
                passed int not null,
                failed int not null,
                warn int not null,
                details jsonb
            )
            """
        )


def insert_result(conn, result: dict):
    with conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor) as cur:
        cur.execute(
            """
            insert into monitoring_validation_results (tool, run_at, status, passed, failed, warn, details)
            values (%s, %s, %s, %s, %s, %s, %s)
            """,
            (
                result.get("tool"),
                datetime.now(timezone.utc),
                result.get("status"),
                int(result.get("passed", 0)),
                int(result.get("failed", 0)),
                int(result.get("warn", 0)),
                json.dumps(result.get("details", {})),
            ),
        )


def write_local_fallback(summary: dict, target_dir: str):
    os.makedirs(target_dir, exist_ok=True)
    out_path = os.path.join(target_dir, "validation_results.json")
    payload = {
        "stored_at": datetime.now(timezone.utc).isoformat(),
        "summary": summary,
    }
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(payload, f, indent=2)
    print(f"Saved validation summary locally at {out_path}")


def creds_present() -> bool:
    required = ["PGDATABASE", "PGUSER", "PGPASSWORD", "PGHOST", "PGPORT"]
    for k in required:
        v = os.getenv(k)
        if not v or v.strip() == "...":
            return False
    return True


def main():
    project_root = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    target_dir = os.path.join(project_root, "target")
    dbt_results_path = os.path.join(target_dir, "run_results.json")
    # Known Soda log locations in this repo
    soda_candidates = [
        os.path.join(project_root, "models", "soda_scan_results.log"),
        os.path.join(project_root, "models", "soda_results.log"),
        os.path.join(project_root, "models", "soda_scan_logs.txt"),
    ]

    dbt_summary = read_dbt_run_results(dbt_results_path)
    soda_summary = None
    for p in soda_candidates:
        s = read_soda_logs(p)
        if s.get("status") != "missing":
            soda_summary = s
            break

    # If DB creds are not present or placeholders, write locally and exit 0
    if not creds_present():
        write_local_fallback(dbt_summary, target_dir)
        if soda_summary:
            write_local_fallback(soda_summary, target_dir)
        return

    try:
        conn = get_conn()
        ensure_table(conn)
        insert_result(conn, dbt_summary)
        if soda_summary:
            insert_result(conn, soda_summary)
        print(
            f"Stored validation summary in Postgres -> tool={dbt_summary['tool']} status={dbt_summary['status']} passed={dbt_summary['passed']} failed={dbt_summary['failed']} warn={dbt_summary['warn']}"
        )
        if soda_summary:
            print(
                f"Stored validation summary in Postgres -> tool={soda_summary['tool']} status={soda_summary['status']} passed={soda_summary['passed']} failed={soda_summary['failed']} warn={soda_summary['warn']}"
            )
    except Exception as e:
        print(f"WARN: DB insert failed ({e}); writing locally instead.")
        write_local_fallback(dbt_summary, target_dir)
        if soda_summary:
            write_local_fallback(soda_summary, target_dir)


if __name__ == "__main__":
    main()


