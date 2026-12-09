from __future__ import annotations

from typing import Any

from fastapi import Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException


class ApiError(Exception):
    """Application error rendered in the same shape as Laravel's API.

    Flutter's ``ApiClient`` reads ``message`` and ``errors`` from the response,
    so keeping this envelope identical means the app needs no special casing
    when the backend is switched from Laravel to FastAPI.
    """

    def __init__(
        self,
        status_code: int,
        message: str,
        errors: dict[str, list[str]] | None = None,
        data: Any = None,
    ) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.message = message
        self.errors = errors or {}
        self.data = data

    def payload(self) -> dict[str, Any]:
        body: dict[str, Any] = {"message": self.message}
        if self.errors:
            body["errors"] = self.errors
        if self.data is not None:
            body["data"] = self.data
        return body


FIELD_LABELS: dict[str, str] = {
    "name": "Nama",
    "email": "Email",
    "phone": "Nomor WhatsApp",
    "password": "Password",
    "password_confirmation": "Konfirmasi password",
    "device_name": "Nama perangkat",
    "bus_id": "Armada",
    "destination_id": "Tujuan",
    "start_date": "Tanggal mulai",
    "end_date": "Tanggal selesai",
    "pickup_point": "Titik jemput",
    "notes": "Catatan",
    "type": "Jenis pembayaran",
    "proof": "Bukti transfer",
    "photo": "Foto",
    "note": "Catatan",
    "company_name": "Nama perusahaan",
    "tagline": "Tagline",
    "description": "Deskripsi",
    "whatsapp": "Nomor WhatsApp",
    "instagram": "Instagram",
    "address": "Alamat",
    "accent_color": "Warna aksen",
    "dp_percentage": "Persentase DP",
    "bank_name": "Nama bank",
    "bank_account_number": "Nomor rekening",
    "bank_account_name": "Nama pemilik rekening",
    "category": "Kategori",
    "capacity": "Kapasitas",
    "price_per_day": "Tarif per hari",
    "status": "Status",
    "sort_order": "Urutan",
    "facilities": "Fasilitas",
    "is_primary": "Foto utama",
    "method": "Metode pembayaran",
    "search": "Pencarian",
}


def _label(loc: tuple[Any, ...]) -> str:
    for part in reversed(loc):
        if isinstance(part, str) and part not in {"body", "query", "path"}:
            return FIELD_LABELS.get(part, part.replace("_", " ").capitalize())
    return "Data"


def _message(error: dict[str, Any]) -> str:
    label = _label(tuple(error.get("loc", ())))
    kind = error.get("type", "")
    ctx = error.get("ctx") or {}

    if kind == "missing":
        return f"{label} wajib diisi."
    if kind == "string_too_short":
        return f"{label} minimal {ctx.get('min_length', 0)} karakter."
    if kind == "string_too_long":
        return f"{label} maksimal {ctx.get('max_length', 0)} karakter."
    if kind == "string_type":
        return f"{label} harus berupa teks."
    if kind in {"int_parsing", "int_type"}:
        return f"{label} harus berupa angka."
    if kind in {"float_parsing", "float_type", "decimal_parsing"}:
        return f"{label} harus berupa angka."
    if kind in {"bool_parsing", "bool_type"}:
        return f"{label} harus berupa boolean."
    if kind in {"date_parsing", "date_from_datetime_parsing", "date_type"}:
        return f"{label} harus berupa tanggal yang valid."
    if kind == "greater_than_equal":
        return f"{label} minimal {ctx.get('ge')}."
    if kind == "greater_than":
        return f"{label} harus lebih dari {ctx.get('gt')}."
    if kind == "less_than_equal":
        return f"{label} maksimal {ctx.get('le')}."
    if kind == "less_than":
        return f"{label} harus kurang dari {ctx.get('lt')}."
    if kind in {"list_type", "tuple_type"}:
        return f"{label} harus berupa daftar."
    if kind == "value_error":
        message = str(error.get("msg", "Nilai tidak valid."))
        return message.removeprefix("Value error, ")
    return str(error.get("msg", f"{label} tidak valid."))


async def api_error_handler(_: Request, exc: ApiError) -> JSONResponse:
    return JSONResponse(status_code=exc.status_code, content=exc.payload())


async def validation_error_handler(
    _: Request, exc: RequestValidationError
) -> JSONResponse:
    errors: dict[str, list[str]] = {}
    for error in exc.errors():
        loc = tuple(error.get("loc", ()))
        field = next(
            (part for part in reversed(loc) if isinstance(part, str) and part not in {"body", "query", "path"}),
            "data",
        )
        errors.setdefault(field, []).append(_message(error))

    first = next((messages[0] for messages in errors.values() if messages), None)
    return JSONResponse(
        status_code=422,
        content={
            "message": first or "Data yang dikirim belum lengkap atau tidak valid.",
            "errors": errors,
        },
    )


async def http_error_handler(_: Request, exc: StarletteHTTPException) -> JSONResponse:
    detail = exc.detail if isinstance(exc.detail, str) else "Permintaan tidak dapat diproses."
    return JSONResponse(status_code=exc.status_code, content={"message": detail})
