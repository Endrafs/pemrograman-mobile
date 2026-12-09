from __future__ import annotations

from fastapi import APIRouter, Depends, Request
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..errors import ApiError
from ..models import User
from ..schemas import LoginPayload, RegisterPayload
from ..security import (
    create_access_token,
    current_token_record,
    get_current_user,
    hash_password,
    parse_bearer_token,
    verify_password,
)
from ..serializers import user_dict

router = APIRouter(tags=["auth"])


@router.post("/register", status_code=201)
def register(payload: RegisterPayload, db: Session = Depends(get_db)):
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

    token = create_access_token(db, user, payload.device_name)
    db.commit()
    db.refresh(user)

    return {
        "message": "Registrasi berhasil.",
        "data": {"user": user_dict(user), "token": token},
    }


@router.post("/login")
def login(payload: LoginPayload, db: Session = Depends(get_db)):
    user = db.scalar(select(User).where(User.email == payload.email))
    if user is None or not verify_password(payload.password, user.password):
        message = "Email atau password salah."
        raise ApiError(422, message, {"email": [message]})

    token = create_access_token(db, user, payload.device_name)
    db.commit()

    return {
        "message": "Login berhasil.",
        "data": {"user": user_dict(user), "token": token},
    }


@router.get("/me")
def me(user: User = Depends(get_current_user)):
    return {"data": user_dict(user)}


@router.post("/logout")
def logout(
    request: Request,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    raw = parse_bearer_token(request.headers.get("authorization"))
    record = current_token_record(db, raw)
    if record is not None:
        db.delete(record)
        db.commit()

    return {"message": "Logout berhasil."}
