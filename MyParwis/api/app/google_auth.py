"""Verifikasi ID token Google untuk login "Masuk dengan Google".

Token diverifikasi oleh endpoint resmi Google (`tokeninfo`) sehingga tanda
tangan, masa berlaku, dan issuer sudah dicek oleh Google. Di sisi aplikasi kita
masih wajib memastikan `aud` cocok dengan OAuth Client ID milik MyParwis dan
email sudah terverifikasi. Dengan begitu token dari aplikasi lain tidak bisa
dipakai untuk masuk ke akun pengguna di sini.
"""

from __future__ import annotations

from typing import Any

import httpx

from .config import settings

GOOGLE_TOKENINFO_URL = "https://oauth2.googleapis.com/tokeninfo"
GOOGLE_ISSUERS = {"accounts.google.com", "https://accounts.google.com"}


class GoogleAuthError(Exception):
    """Token Google tidak valid, kedaluwarsa, atau konfigurasi belum diisi."""


async def verify_google_id_token(id_token: str) -> dict[str, Any]:
    """Kembalikan klaim token Google setelah lolos semua pemeriksaan."""
    allowed_audiences = settings.google_client_id_set
    if not allowed_audiences:
        raise GoogleAuthError(
            "Login Google belum diaktifkan di server. "
            "Isi GOOGLE_CLIENT_IDS terlebih dahulu."
        )

    token = id_token.strip()
    if not token:
        raise GoogleAuthError("Token Google wajib diisi.")

    try:
        async with httpx.AsyncClient(timeout=10.0) as client:
            response = await client.get(
                GOOGLE_TOKENINFO_URL,
                params={"id_token": token},
            )
    except httpx.HTTPError as error:
        raise GoogleAuthError(
            "Tidak dapat memverifikasi token Google. Coba lagi."
        ) from error

    if response.status_code != 200:
        raise GoogleAuthError("Token Google tidak valid atau sudah kedaluwarsa.")

    try:
        payload = response.json()
    except ValueError as error:
        raise GoogleAuthError("Respons verifikasi Google tidak dapat dibaca.") from error

    if not isinstance(payload, dict):
        raise GoogleAuthError("Respons verifikasi Google tidak valid.")

    audience = payload.get("aud")
    if audience not in allowed_audiences:
        raise GoogleAuthError("Token Google berasal dari aplikasi yang tidak dikenal.")

    if payload.get("iss") not in GOOGLE_ISSUERS:
        raise GoogleAuthError("Penerbit token Google tidak dikenal.")

    verified = payload.get("email_verified")
    if str(verified).strip().lower() not in {"true", "1"}:
        raise GoogleAuthError("Email akun Google belum terverifikasi.")

    email = str(payload.get("email") or "").strip().lower()
    subject = str(payload.get("sub") or "").strip()
    if not email or not subject:
        raise GoogleAuthError("Token Google tidak memuat email atau ID pengguna.")

    return payload
