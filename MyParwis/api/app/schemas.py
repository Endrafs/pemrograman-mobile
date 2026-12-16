from __future__ import annotations

import re
from datetime import date

from pydantic import BaseModel, Field, field_validator, model_validator

EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


class LoginPayload(BaseModel):
    email: str = Field(min_length=1, max_length=255)
    password: str = Field(min_length=1)
    device_name: str | None = Field(default=None, max_length=100)

    @field_validator("email")
    @classmethod
    def validate_email(cls, value: str) -> str:
        value = value.strip().lower()
        if not EMAIL_RE.match(value):
            raise ValueError("Format email tidak valid.")
        return value


class RegisterPayload(BaseModel):
    name: str = Field(min_length=1, max_length=255)
    email: str = Field(min_length=1, max_length=255)
    phone: str = Field(min_length=1, max_length=30)
    password: str = Field(min_length=8)
    password_confirmation: str = Field(min_length=1)
    device_name: str | None = Field(default=None, max_length=100)

    @field_validator("email")
    @classmethod
    def validate_email(cls, value: str) -> str:
        value = value.strip().lower()
        if not EMAIL_RE.match(value):
            raise ValueError("Format email tidak valid.")
        return value


class GoogleLoginPayload(BaseModel):
    """ID token dari `google_sign_in` di aplikasi Flutter."""

    id_token: str = Field(min_length=1)
    device_name: str | None = Field(default=None, max_length=100)


class BookingPayload(BaseModel):
    bus_id: int
    destination_id: int | None = None
    start_date: date
    end_date: date
    pickup_point: str = Field(min_length=1, max_length=255)
    notes: str | None = Field(default=None, max_length=1000)


class SnapPayload(BaseModel):
    type: str = Field(min_length=1)


class SimulatePayload(BaseModel):
    method: str | None = Field(default=None, max_length=40)


class NotePayload(BaseModel):
    note: str | None = Field(default=None, max_length=500)


class RequiredNotePayload(BaseModel):
    note: str = Field(min_length=1, max_length=500)


class BusPayload(BaseModel):
    name: str = Field(min_length=1, max_length=255)
    plate_number: str | None = Field(default=None, max_length=30)
    category: str = Field(min_length=1, max_length=30)
    capacity: int = Field(ge=1, le=200)
    unit_count: int | None = Field(default=1, ge=1, le=999)
    facilities: list[str] | None = None
    description: str | None = None
    address: str | None = None
    whatsapp: str | None = Field(default=None, max_length=30)
    instagram: str | None = Field(default=None, max_length=100)
    email: str | None = Field(default=None, max_length=255)
    facebook: str | None = Field(default=None, max_length=255)
    official_link: str | None = Field(default=None, max_length=512)
    video_url: str | None = Field(default=None, max_length=512)
    terms: str | None = None
    payment_terms: str | None = None
    price_per_day: float = Field(ge=0)
    status: str = Field(min_length=1, max_length=30)
    sort_order: int | None = Field(default=0, ge=0, le=9999)

    @model_validator(mode="after")
    def validate_seats(self) -> "BusPayload":
        allowed = {
            "big_bus": [50, 59],
            "medium_bus": [30],
        }
        if self.category not in allowed:
            raise ValueError("Kategori PO Bus harus Big Bus atau Medium Bus.")
        if self.capacity not in allowed[self.category]:
            options = " / ".join(str(seat) for seat in allowed[self.category])
            raise ValueError(f"Jumlah seat untuk kategori ini harus {options}.")
        if self.email and self.email.strip():
            if not EMAIL_RE.match(self.email.strip()):
                raise ValueError("Format email reservasi tidak valid.")
        return self


class SettingsPayload(BaseModel):
    company_name: str = Field(min_length=1, max_length=255)
    tagline: str | None = Field(default=None, max_length=255)
    description: str | None = None
    whatsapp: str | None = Field(default=None, max_length=30)
    instagram: str | None = Field(default=None, max_length=100)
    address: str | None = Field(default=None, max_length=255)
    accent_color: str = Field(min_length=7, max_length=7)
    dp_percentage: int = Field(ge=1, le=100)
    bank_name: str | None = Field(default=None, max_length=100)
    bank_account_number: str | None = Field(default=None, max_length=50)
    bank_account_name: str | None = Field(default=None, max_length=255)

    @field_validator("accent_color")
    @classmethod
    def validate_accent(cls, value: str) -> str:
        if not re.match(r"^#[0-9a-fA-F]{6}$", value.strip()):
            raise ValueError("Warna aksen harus berupa kode hex, contoh #7C3AED.")
        return value.strip().upper()
