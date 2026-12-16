from __future__ import annotations

import secrets
from datetime import datetime
from typing import Annotated

from fastapi import APIRouter, Depends, File, Request, UploadFile
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..errors import ApiError
from ..google_auth import GoogleAuthError, verify_google_id_token
from ..models import User
from ..schemas import GoogleLoginPayload, LoginPayload, RegisterPayload
from ..security import (
    create_jwt,
    current_token_record,
    get_current_user,
    hash_password,
    parse_bearer_token,
    verify_password,
)
from ..serializers import user_dict
from ..services.storage import delete_file, save_upload

router = APIRouter(tags=["auth"])


def _session_payload(user: User) -> dict:
    """Token JWT + data pengguna.

    `token` dipertahankan sebagai alias `access_token` supaya klien lama
    (dan format respons sebelumnya) tetap bekerja.
    """
    token = create_jwt(user)
    return {
        "user": user_dict(user),
        "token": token,
        "access_token": token,
        "token_type": "bearer",
    }


def _authenticate(
    db: Session, email: str, password: str, *, status_code: int
) -> User:
    user = db.scalar(select(User).where(User.email == email.strip().lower()))
    # Pesan sengaja sama untuk email salah maupun password salah (pertemuan 10).
    if user is None or not verify_password(password, user.password):
        message = "Email atau password salah."
        raise ApiError(status_code, message, {"email": [message]})
    if not user.is_active:
        raise ApiError(403, "Akun dinonaktifkan oleh admin.")
    return user


def _register(db: Session, payload: RegisterPayload) -> dict:
    if payload.password != payload.password_confirmation:
        message = "Konfirmasi password tidak cocok."
        raise ApiError(422, message, {"password": [message]})

    existing = db.scalar(select(User.id).where(User.email == payload.email))
    if existing is not None:
        message = "Email sudah terdaftar."
        raise ApiError(422, message, {"email": [message]})

    user = User(
        name=payload.name.strip(),
        email=payload.email.strip().lower(),
        phone=payload.phone.strip(),
        role=User.ROLE_CUSTOMER,
        password=hash_password(payload.password),
    )
    db.add(user)
    db.flush()
    db.commit()
    db.refresh(user)

    return {
        "message": "Registrasi berhasil.",
        "data": _session_payload(user),
    }


@router.post("/register", status_code=201)
def register(payload: RegisterPayload, db: Session = Depends(get_db)):
    """Registrasi JSON (dipakai aplikasi Flutter)."""
    return _register(db, payload)


@router.post("/login")
def login(payload: LoginPayload, db: Session = Depends(get_db)):
    """Login JSON (dipakai aplikasi Flutter), mengembalikan JWT."""
    # 422 dipertahankan agar pesan validasi Flutter tetap sama seperti versi
    # sebelumnya; endpoint form `/auth/login` memakai 401 sesuai standar OAuth2.
    user = _authenticate(db, payload.email, payload.password, status_code=422)
    return {"message": "Login berhasil.", "data": _session_payload(user)}


# --- Alias sesuai modul pertemuan 10 -------------------------------------


@router.post("/auth/register", status_code=201)
def auth_register(payload: RegisterPayload, db: Session = Depends(get_db)):
    return _register(db, payload)


@router.post("/auth/login")
def auth_login(
    form: Annotated[OAuth2PasswordRequestForm, Depends()],
    db: Session = Depends(get_db),
):
    """Login OAuth2 (form `username` = email) untuk Swagger `Authorize`."""
    user = _authenticate(db, form.username, form.password, status_code=401)
    token = create_jwt(user)
    return {
        "access_token": token,
        "token_type": "bearer",
        "token": token,
        "user": user_dict(user),
    }


def _google_picture(value: object) -> str | None:
    """URL foto Google hanya disimpan bila aman dan muat di kolom avatar."""
    if not isinstance(value, str):
        return None
    picture = value.strip()
    if not picture.startswith(("http://", "https://")):
        return None
    # Kolom `users.avatar_path` bertipe VARCHAR(255) agar kompatibel dengan
    # database Laravel yang sudah ada.
    if len(picture) > 255:
        return None
    return picture


@router.post("/auth/google")
async def auth_google(payload: GoogleLoginPayload, db: Session = Depends(get_db)):
    """Login dengan akun Google.

    Aplikasi mengirim ID token dari `google_sign_in`. Server memverifikasinya
    ke Google, lalu membuat akun baru atau menautkan akun lama berdasarkan
    email. Foto profil Google disimpan sebagai avatar pengguna.
    """
    try:
        profile = await verify_google_id_token(payload.id_token)
    except GoogleAuthError as error:
        raise ApiError(401, str(error), {"id_token": [str(error)]}) from error

    google_id = str(profile["sub"]).strip()
    email = str(profile["email"]).strip().lower()
    name = str(profile.get("name") or email.split("@")[0]).strip() or "Pengguna Google"
    picture = _google_picture(profile.get("picture"))

    user = db.scalar(select(User).where(User.google_id == google_id))
    if user is None:
        user = db.scalar(select(User).where(User.email == email))

    if user is not None and not user.is_active:
        raise ApiError(403, "Akun dinonaktifkan oleh admin.")

    if user is None:
        user = User(
            name=name[:255],
            email=email,
            phone=None,
            role=User.ROLE_CUSTOMER,
            # Password acak: akun Google tidak bisa masuk lewat form password
            # sampai pengguna mengatur password sendiri.
            password=hash_password(secrets.token_urlsafe(32)),
            google_id=google_id,
            avatar_path=picture,
            email_verified_at=datetime.utcnow(),
        )
        db.add(user)
    else:
        if user.google_id is not None and user.google_id != google_id:
            message = "Email ini sudah terhubung ke akun Google lain."
            raise ApiError(409, message, {"email": [message]})
        changed = False
        if user.google_id is None:
            user.google_id = google_id
            changed = True
        # Jangan menimpa avatar yang sudah diunggah admin/pengguna.
        if picture and not user.avatar_path:
            user.avatar_path = picture
            changed = True
        if not user.name and name:
            user.name = name[:255]
            changed = True
        if user.email_verified_at is None:
            user.email_verified_at = datetime.utcnow()
            changed = True
        if changed:
            db.add(user)

    db.flush()
    db.commit()
    db.refresh(user)

    return {
        "message": "Login Google berhasil.",
        "data": _session_payload(user),
    }


@router.get("/me")
def me(user: User = Depends(get_current_user)):
    return {"data": user_dict(user)}


@router.get("/users/me")
def users_me(user: User = Depends(get_current_user)):
    return {"data": user_dict(user)}


@router.post("/users/me/avatar")
@router.post("/me/avatar")
async def update_avatar(
    avatar: UploadFile = File(...),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    """Unggah foto profil pengguna (JPG/PNG/WEBP).

    Foto disimpan di `storage/avatars` dan URL-nya dikembalikan sebagai
    `avatar_url`. Foto lama yang tersimpan di storage ikut dihapus agar tidak
    menumpuk; URL eksternal (mis. foto Google) tidak disentuh.
    """
    data = await avatar.read()
    path = save_upload(
        data,
        filename=avatar.filename,
        content_type=avatar.content_type,
        folder="avatars",
        field_label="Foto profil",
    )

    old_path = user.avatar_path
    user.avatar_path = path
    db.add(user)
    db.commit()
    db.refresh(user)

    if old_path and not old_path.startswith(("http://", "https://")):
        delete_file(old_path)

    return {"message": "Foto profil diperbarui.", "data": user_dict(user)}


@router.delete("/users/me/avatar")
@router.delete("/me/avatar")
def delete_avatar(
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    old_path = user.avatar_path
    user.avatar_path = None
    db.add(user)
    db.commit()
    db.refresh(user)

    if old_path and not old_path.startswith(("http://", "https://")):
        delete_file(old_path)

    return {"message": "Foto profil dihapus.", "data": user_dict(user)}


@router.get("/auth/me")
def auth_me(user: User = Depends(get_current_user)):
    return {"data": user_dict(user)}


@router.post("/logout")
def logout(
    request: Request,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    """Logout. Token JWT bersifat stateless, jadi klien menghapusnya sendiri.

    Token Sanctum lama (bila masih ada) tetap dicabut dari database.
    """
    raw = parse_bearer_token(request.headers.get("authorization"))
    record = current_token_record(db, raw)
    if record is not None:
        db.delete(record)
        db.commit()

    return {
        "message": "Logout berhasil. Hapus token dari perangkat.",
        "data": {"user_id": user.id},
    }


@router.post("/auth/logout")
def auth_logout(
    request: Request,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    return logout(request=request, db=db, user=user)
