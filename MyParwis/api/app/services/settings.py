from __future__ import annotations

from sqlalchemy import select
from sqlalchemy.orm import Session

from ..models import AppSetting


def current_settings(db: Session) -> AppSetting:
    row = db.scalar(select(AppSetting).order_by(AppSetting.id).limit(1))
    if row is None:
        row = AppSetting(**AppSetting.defaults())
        db.add(row)
        db.flush()
    return row
