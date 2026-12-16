from __future__ import annotations

import os
import sqlite3
import subprocess
import sys
from pathlib import Path

API_DIR = Path(__file__).resolve().parents[1]


def test_alembic_upgrade_creates_expected_schema(tmp_path):
    """`python -m app.migrate` menerapkan revisi 0001-0003 dari nol."""
    database = tmp_path / "migrations.db"
    env = {
        **os.environ,
        "DATABASE_URL": f"sqlite:///{database}",
        "STORAGE_ROOT": str(tmp_path / "storage"),
    }

    result = subprocess.run(
        [sys.executable, "-m", "app.migrate"],
        cwd=API_DIR,
        env=env,
        capture_output=True,
        text=True,
    )
    assert result.returncode == 0, result.stderr

    connection = sqlite3.connect(database)
    try:
        tables = {
            row[0]
            for row in connection.execute(
                "SELECT name FROM sqlite_master WHERE type='table'"
            )
        }
        assert {
            "users",
            "buses",
            "bus_photos",
            "destinations",
            "bookings",
            "payments",
            "booking_status_histories",
            "app_settings",
            "personal_access_tokens",
            "alembic_version",
        } <= tables

        user_columns = {
            row[1] for row in connection.execute("PRAGMA table_info(users)")
        }
        assert "is_active" in user_columns
        assert "google_id" in user_columns

        revision = connection.execute(
            "SELECT version_num FROM alembic_version"
        ).fetchone()
        assert revision is not None and revision[0] == "0003"
    finally:
        connection.close()
