from __future__ import annotations

import re
from datetime import date

from pydantic import BaseModel, Field, field_validator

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
    facilities: list[str] | None = None
    description: str | None = None
    price_per_day: float = Field(ge=0)
    status: str = Field(min_length=1, max_length=30)
    sort_order: int | None = Field(default=0, ge=0, le=9999)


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
