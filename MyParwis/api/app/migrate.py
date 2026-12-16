"""Utilitas migrasi database berbasis Alembic (pertemuan 9).

Database yang dibuat sebelum Alembic dipakai (oleh `Base.metadata.create_all`)
belum punya tabel `alembic_version`. `ensure_schema` menandainya sebagai
revisi `0001` lebih dulu, lalu menerapkan revisi berikutnya. Dengan begitu
tidak ada tabel yang dibuat dua kali.
"""

from __future__ import annotations

from alembic import command
from alembic.config import Config
from sqlalchemy import inspect

from .config import BASE_DIR, settings
from .database import engine

# Revisi yang merepresentasikan skema lama hasil `create_all`.
BASE_REVISION = "0001"


def alembic_config() -> Config:
    config = Config(str(BASE_DIR / "alembic.ini"))
    config.set_main_option("script_location", str(BASE_DIR / "alembic"))
    # Alembic memakai `%` untuk interpolasi config, jadi escape dulu.
    config.set_main_option("sqlalchemy.url", settings.database_url.replace("%", "%%"))
    return config


def ensure_schema() -> None:
    """Terapkan semua revisi Alembic yang belum dijalankan (idempoten)."""
    config = alembic_config()
    tables = set(inspect(engine).get_table_names())

    if "alembic_version" not in tables and "users" in tables:
        # Database lama: tandai sebagai baseline tanpa menjalankan 0001.
        command.stamp(config, BASE_REVISION)

    command.upgrade(config, "head")


def main() -> None:
    ensure_schema()
    print("[migrate] Skema database sudah pada revisi terbaru (head).")


if __name__ == "__main__":
    main()
