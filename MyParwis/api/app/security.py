from __future__ import annotations

import hashlib
import secrets
from datetime import datetime, timedelta, timezone
from typing import Any

import bcrypt
import jwt
from fastapi import Depends, Request
from fastapi.security import OAuth2PasswordBearer
from pwdlib import PasswordHash
from sqlalchemy.orm import Session

from .config import settings
from .database import get_db
from .errors import ApiError
from .models import PersonalAccessToken, User

TOKENABLE_TYPE = "App\\Models\\User"

# Pertemuan 10: klien mengirim `Authorization: Bearer <token>`.
# `tokenUrl` dipakai tombol "Authorize" di Swagger UI (/docs).
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/api/auth/login", auto_error=False)

# Argon2id adalah algoritma hash password yang direkomendasikan saat ini
# (pertemuan 10). Akun lama yang dibuat Laravel masih memakai bcrypt, jadi
# `verify_password` menerima keduanya.
_password_hash = PasswordHash.recommended()


def hash_password(password: str) -> str:
    """Hash password baru memakai Argon2id."""
    return _password_hash.hash(password)


def verify_password(password: str, hashed: str) -> bool:
    """Verifikasi hash Argon2 (baru) atau bcrypt (akun lama Laravel)."""
    if not hashed:
        return False

    if hashed.startswith("$argon2"):
        try:
            return _password_hash.verify(password, hashed)
        except Exception:  # noqa: BLE001 - hash rusak tidak boleh crash
            return False

    try:
        candidate = hashed.replace("$2y$", "$2b$").encode("utf-8")
        return bcrypt.checkpw(password.encode("utf-8"), candidate)
    except (ValueError, TypeError):
        return False


def create_jwt(user: User) -> str:
    """Buat access token JWT berisi `sub` (id pengguna) dan `exp`."""
    now = datetime.now(timezone.utc)
    payload: dict[str, Any] = {
        "sub": str(user.id),
        "iat": now,
        "exp": now + timedelta(minutes=settings.access_token_minutes),
        "role": user.role,
        # `jti` membuat setiap token unik meski dibuat pada detik yang sama.
        "jti": secrets.token_urlsafe(12),
    }
    return jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)


def decode_jwt(token: str) -> dict[str, Any]:
    """Rusak, palsu, atau kedaluwarsa -> `jwt.InvalidTokenError`."""
    return jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algorithm])


def is_jwt(token: str | None) -> bool:
    return bool(token) and token.count(".") == 2


def create_access_token(db: Session, user: User, device_name: str | None = None) -> str:
    """Create a Sanctum-compatible plain text token.

    Dipertahankan agar token lama yang sudah tersimpan di perangkat pengguna
    tetap bisa dipakai. Login baru memakai JWT (lihat [create_jwt]).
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
    """Cari pengguna dari JWT (pertemuan 10) atau token Sanctum lama."""
    if not raw_token:
        return None

    if is_jwt(raw_token):
        try:
            payload = decode_jwt(raw_token)
            user_id = int(payload.get("sub", ""))
        except (jwt.PyJWTError, TypeError, ValueError):
            return None
        return db.get(User, user_id)

    if "|" not in raw_token:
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


def current_token_record(
    db: Session, raw_token: str | None
) -> PersonalAccessToken | None:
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
    token: str | None = Depends(oauth2_scheme),
    db: Session = Depends(get_db),
) -> User:
    raw = token or parse_bearer_token(request.headers.get("authorization"))
    user = user_from_token(db, raw)
    if user is None:
        raise ApiError(401, "Token tidak valid atau sudah kedaluwarsa.")
    if not user.is_active:
        raise ApiError(403, "Akun dinonaktifkan oleh admin.")
    return user


def get_admin_user(user: User = Depends(get_current_user)) -> User:
    if not user.is_admin:
        raise ApiError(403, "Akses hanya untuk admin.")
    return user
