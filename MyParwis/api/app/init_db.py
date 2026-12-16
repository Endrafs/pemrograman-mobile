"""Siapkan skema database saat volume MySQL Docker masih kosong.

Dijalankan sebagai layanan sekali pakai (`db-init`) sebelum API menyala:

    python -m app.init_db

Sejak pertemuan 9 skema dikelola dengan migrasi Alembic (`app.migrate`),
sehingga database lama maupun baru berakhir pada revisi yang sama.
"""

from __future__ import annotations

import time

from sqlalchemy import inspect, text

from .database import engine
from .migrate import ensure_schema


BUS_COLUMNS: dict[str, str] = {
    "unit_count": "INTEGER NOT NULL DEFAULT 1",
    "address": "TEXT NULL",
    "whatsapp": "VARCHAR(30) NULL",
    "instagram": "VARCHAR(100) NULL",
    "email": "VARCHAR(255) NULL",
    "facebook": "VARCHAR(255) NULL",
    "official_link": "VARCHAR(512) NULL",
    "video_url": "VARCHAR(512) NULL",
    "video_path": "VARCHAR(255) NULL",
    "logo_path": "VARCHAR(255) NULL",
    "terms": "TEXT NULL",
    "payment_terms": "TEXT NULL",
}


def _upgrade_bus_columns(connection) -> list[str]:
    """Tambahkan kolom PO Bus pada volume MySQL lama tanpa reset data."""
    existing = {column["name"] for column in inspect(connection).get_columns("buses")}
    added: list[str] = []

    for name, definition in BUS_COLUMNS.items():
        if name in existing:
            continue
        connection.execute(text(f"ALTER TABLE buses ADD COLUMN {name} {definition}"))
        added.append(name)

    # Normalisasi data lama agar UI hanya melihat dua kategori resmi.
    connection.execute(
        text(
            "UPDATE buses SET category = 'big_bus' "
            "WHERE category IS NULL OR category NOT IN ('big_bus', 'medium_bus')"
        )
    )
    connection.execute(
        text("UPDATE buses SET unit_count = 1 WHERE unit_count IS NULL OR unit_count < 1")
    )
    return added


def main() -> None:
    last_error: Exception | None = None

    for attempt in range(1, 31):
        try:
            ensure_schema()
            with engine.begin() as connection:
                added = _upgrade_bus_columns(connection)
                version = connection.execute(text("SELECT VERSION()")).scalar()
            suffix = f" (+{len(added)} kolom PO Bus)" if added else ""
            print(f"[db-init] Skema siap. MySQL {version}{suffix}")
            return
        except Exception as exception:  # noqa: BLE001 - ulangi sampai DB siap
            last_error = exception
            print(f"[db-init] Menunggu database ({attempt}/30): {exception}")
            time.sleep(2)

    raise SystemExit(f"[db-init] Database tidak dapat dihubungi: {last_error}")


if __name__ == "__main__":
    main()
