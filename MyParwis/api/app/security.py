from __future__ import annotations

import hashlib
import secrets
from datetime import datetime

import bcrypt
from fastapi import Depends, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select
from sqlalchemy.orm import Session

from .database import get_db
from .errors import ApiError
from .models import PersonalAccessToken, User

TOKENABLE_TYPE = "App\\Models\\User"

bearer_scheme = HTTPBearer(auto_error=False)


def hash_password(password: str) -> str:
    """Hash a password with bcrypt using Laravel's ``$2y$`` prefix."""
    hashed = bcrypt.hashpw(password.encode("utf-8"), bcrypt.gensalt(rounds=12))
    return hashed.decode("utf-8").replace("$2b$", "$2y$")


def verify_password(password: str, hashed: str) -> bool:
    if not hashed:
        return False
    try:
        candidate = hashed.replace("$2y$", "$2b$").encode("utf-8")
        return bcrypt.checkpw(password.encode("utf-8"), candidate)
    except (ValueError, TypeError):
        return False


def create_access_token(db: Session, user: User, device_name: str | None = None) -> str:
    """Create a Sanctum-compatible plain text token.

    Laravel stores ``sha256(<random 40 chars>)`` in ``personal_access_tokens``
    and hands the client ``<id>|<random 40 chars>``. Creating the row the same
    way means tokens issued by FastAPI can be used against Laravel and vice
    versa.
    """
    plain = secrets.token_urlsafe(30)[:40]
    if len(plain) < 40:
        plain = (plain + secrets.token_hex(20))[:40]
    token_hash = hashlib.sha256(plain.encode("utf-8")).hexdigest()
    now = datetime.utcnow()

    record = PersonalAccessToken(
        tokenable_type=TOKENABLE_TYPE,
        tokenable_id=user.id,
        name=(device_name or "mobile").strip()[:255] or "mobile",
        token=token_hash,
        abilities='["*"]',
        created_at=now,
        updated_at=now,
    )
    db.add(record)
    db.flush()

    return f"{record.id}|{plain}"


def parse_bearer_token(header: str | None) -> str | None:
    if not header:
        return None
    value = header.strip()
    if value.lower().startswith("bearer "):
        value = value[7:].strip()
    return value or None


def user_from_token(db: Session, raw_token: str | None) -> User | None:
    if not raw_token or "|" not in raw_token:
        return None

    token_id, plain = raw_token.split("|", 1)
    if not token_id.isdigit() or not plain:
        return None

    record = db.get(PersonalAccessToken, int(token_id))
    if record is None or record.tokenable_type != TOKENABLE_TYPE:
        return None
    if record.token != hashlib.sha256(plain.encode("utf-8")).hexdigest():
        return None
    if record.expires_at is not None and record.expires_at < datetime.utcnow():
        return None

    user = db.get(User, record.tokenable_id)
    if user is None:
        return None

    record.last_used_at = datetime.utcnow()
    db.flush()
    return user


def current_token_record(db: Session, raw_token: str | None) -> PersonalAccessToken | None:
    if not raw_token or "|" not in raw_token:
        return None
    token_id, plain = raw_token.split("|", 1)
    if not token_id.isdigit() or not plain:
        return None
    record = db.get(PersonalAccessToken, int(token_id))
    if record is None:
        return None
    if record.token != hashlib.sha256(plain.encode("utf-8")).hexdigest():
        return None
    return record


def get_current_user(
    request: Request,
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
    db: Session = Depends(get_db),
) -> User:
    raw = credentials.credentials if credentials else None
    if raw is None:
        raw = parse_bearer_token(request.headers.get("authorization"))
    user = user_from_token(db, raw)
    if user is None:
        raise ApiError(401, "Unauthenticated.")
    return user


def get_admin_user(user: User = Depends(get_current_user)) -> User:
    if not user.is_admin:
        raise ApiError(403, "Akses hanya untuk admin.")
    return user
