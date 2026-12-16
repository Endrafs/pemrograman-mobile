from __future__ import annotations

from contextvars import ContextVar, Token
from datetime import date, datetime
from decimal import Decimal
from typing import Any
from urllib.parse import urlsplit

from .config import settings
from .models import (
    AppSetting,
    Booking,
    BookingStatusHistory,
    Bus,
    BusPhoto,
    Destination,
    Payment,
    User,
)
from .services.storage import storage_root

_request_base_url: ContextVar[str | None] = ContextVar(
    "request_base_url", default=None
)


def set_request_base_url(value: str | None) -> Token[str | None]:
    return _request_base_url.set(value)


def reset_request_base_url(token: Token[str | None]) -> None:
    _request_base_url.reset(token)


def _is_loopback(url: str) -> bool:
    host = (urlsplit(url).hostname or "").lower()
    return host in {"localhost", "127.0.0.1", "::1"}


def _media_base_url() -> str:
    configured = settings.public_base_url.rstrip("/")
    if configured and not _is_loopback(configured):
        return configured
    return (_request_base_url.get() or configured).rstrip("/")


def money(value: Any) -> str:
    amount = float(value or 0)
    return "Rp" + f"{round(amount):,}".replace(",", ".")


def iso(value: datetime | date | None) -> str | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        return value.isoformat()
    return value.isoformat()


def storage_url(path: str | None) -> str | None:
    if not path:
        return None
    if path.startswith("http://") or path.startswith("https://"):
        return path
    return f"{_media_base_url()}/storage/{path.lstrip('/')}"


def existing_storage_url(path: str | None) -> str | None:
    """Return a URL only when the stored file still exists on disk."""
    if not path:
        return None
    if path.startswith("http://") or path.startswith("https://"):
        return path
    if not (storage_root() / path.lstrip("/")).is_file():
        return None
    return storage_url(path)


def user_dict(user: User) -> dict[str, Any]:
    return {
        "id": user.id,
        "name": user.name,
        "email": user.email,
        "phone": user.phone,
        "role": user.role,
        "is_active": bool(user.is_active),
        "avatar_url": storage_url(user.avatar_path),
        "created_at": iso(user.created_at),
    }


def bus_photo_dict(photo: BusPhoto) -> dict[str, Any]:
    return {
        "id": photo.id,
        "url": storage_url(photo.path),
        "is_primary": bool(photo.is_primary),
        "sort_order": photo.sort_order,
    }


def bus_dict(bus: Bus) -> dict[str, Any]:
    photos = sorted(bus.photos or [], key=lambda item: item.sort_order or 0)
    primary = next((photo for photo in photos if photo.is_primary), None)
    if primary is None and photos:
        primary = photos[0]

    return {
        "id": bus.id,
        "name": bus.name,
        "slug": bus.slug,
        "plate_number": bus.plate_number,
        "category": bus.category,
        "category_label": Bus.category_labels().get(bus.category, bus.category),
        "capacity": bus.capacity,
        "seat_count": bus.capacity,
        "unit_count": bus.unit_count or 1,
        "facilities": bus.facilities or [],
        "description": bus.description,
        "address": bus.address,
        "whatsapp": bus.whatsapp,
        "instagram": bus.instagram,
        "email": bus.email,
        "facebook": bus.facebook,
        "official_link": bus.official_link,
        "video_url": bus.video_url,
        "video_path": bus.video_path,
        "video_path_url": existing_storage_url(bus.video_path),
        "logo_path": bus.logo_path,
        "logo_url": storage_url(bus.logo_path),
        "terms": bus.terms,
        "payment_terms": bus.payment_terms,
        "price_per_day": float(bus.price_per_day or 0),
        "price_label": money(bus.price_per_day),
        "status": bus.status,
        "status_label": Bus.status_labels().get(bus.status, bus.status),
        "sort_order": bus.sort_order,
        "primary_photo_url": storage_url(primary.path) if primary else None,
        "photos": [bus_photo_dict(photo) for photo in photos],
    }


def destination_dict(destination: Destination) -> dict[str, Any]:
    return {
        "id": destination.id,
        "name": destination.name,
        "slug": destination.slug,
        "additional_price": float(destination.additional_price or 0),
        "additional_price_label": money(destination.additional_price),
    }


def payment_dict(payment: Payment, *, include_booking: bool = False) -> dict[str, Any]:
    status_label = Payment.status_labels().get(payment.status, payment.status)
    if payment.is_midtrans and payment.status == Payment.STATUS_UNVERIFIED:
        status_label = "Menunggu Pembayaran"

    payload: dict[str, Any] = {
        "id": payment.id,
        "type": payment.type,
        "type_label": Payment.type_labels().get(payment.type, payment.type),
        "amount": float(payment.amount or 0),
        "amount_label": money(payment.amount),
        "provider": payment.provider or Payment.PROVIDER_MANUAL,
        "provider_label": "Midtrans" if payment.is_midtrans else "Transfer Manual",
        "is_midtrans": payment.is_midtrans,
        "provider_order_id": payment.provider_order_id,
        "snap_token": payment.snap_token,
        "snap_redirect_url": payment.snap_redirect_url,
        "proof_url": storage_url(payment.proof_path),
        "status": payment.status,
        "status_label": status_label,
        "note": payment.note,
        "verified_at": iso(payment.verified_at),
        "paid_at": iso(payment.paid_at),
        "created_at": iso(payment.created_at),
    }

    if include_booking and payment.booking is not None:
        booking = payment.booking
        customer = None
        if booking.user is not None:
            customer = {
                "id": booking.user.id,
                "name": booking.user.name,
                "email": booking.user.email,
                "phone": booking.user.phone,
            }
        payload["booking"] = {
            "id": booking.id,
            "code": booking.code,
            "status": booking.status,
            "status_label": Booking.status_labels().get(booking.status, booking.status),
            "total_price": float(booking.total_price or 0),
            "total_price_label": money(booking.total_price),
            "customer": customer,
            "bus": (
                {"id": booking.bus.id, "name": booking.bus.name}
                if booking.bus is not None
                else None
            ),
        }

    return payload


def status_history_dict(history: BookingStatusHistory) -> dict[str, Any]:
    return {
        "status": history.status,
        "status_label": Booking.status_labels().get(history.status, history.status),
        "note": history.note,
        "created_at": iso(history.created_at),
    }


def booking_dict(
    booking: Booking,
    app_settings: AppSetting,
    *,
    include_customer: bool = False,
) -> dict[str, Any]:
    payments = list(booking.payments or [])
    paid_amount = sum(
        float(payment.amount or 0)
        for payment in payments
        if payment.status == Payment.STATUS_APPROVED
    )
    total_price = float(booking.total_price or 0)

    approved_dp = any(
        payment.type == Payment.TYPE_DP and payment.status == Payment.STATUS_APPROVED
        for payment in payments
    )
    pending_manual = any(
        payment.status == Payment.STATUS_UNVERIFIED and not payment.is_midtrans
        for payment in payments
    )

    if booking.status in {Booking.STATUS_CANCELLED, Booking.STATUS_COMPLETED}:
        next_payment_type = None
    elif pending_manual:
        next_payment_type = None
    elif not approved_dp:
        next_payment_type = Payment.TYPE_DP
    elif paid_amount < total_price:
        next_payment_type = Payment.TYPE_SETTLEMENT
    else:
        next_payment_type = None

    if booking.status == Booking.STATUS_PENDING:
        can_be_cancelled = True
    elif booking.status == Booking.STATUS_WAITING_VERIFICATION:
        can_be_cancelled = not approved_dp
    else:
        can_be_cancelled = False

    payload: dict[str, Any] = {
        "id": booking.id,
        "code": booking.code,
        "status": booking.status,
        "status_label": Booking.status_labels().get(booking.status, booking.status),
        "start_date": iso(booking.start_date),
        "end_date": iso(booking.end_date),
        "days": booking.days,
        "pickup_point": booking.pickup_point,
        "notes": booking.notes,
    }

    if include_customer and booking.user is not None:
        payload["customer"] = {
            "id": booking.user.id,
            "name": booking.user.name,
            "email": booking.user.email,
            "phone": booking.user.phone,
        }

    bus = booking.bus
    photos = sorted(bus.photos or [], key=lambda item: item.sort_order or 0) if bus else []
    primary_photo = next((photo for photo in photos if photo.is_primary), None)
    if primary_photo is None and photos:
        primary_photo = photos[0]

    payload["bus"] = (
        {
            "id": bus.id,
            "name": bus.name,
            "category_label": Bus.category_labels().get(bus.category, bus.category),
            "capacity": bus.capacity,
            "primary_photo_url": storage_url(primary_photo.path) if primary_photo else None,
        }
        if bus is not None
        else None
    )

    payload["destination"] = (
        {
            "id": booking.destination.id,
            "name": booking.destination.name,
            "additional_price": float(booking.destination.additional_price or 0),
        }
        if booking.destination is not None
        else None
    )

    payload.update(
        {
            "unit_price": float(booking.unit_price or 0),
            "unit_price_label": money(booking.unit_price),
            "destination_fee": float(booking.destination_fee or 0),
            "destination_fee_label": money(booking.destination_fee),
            "total_price": total_price,
            "total_price_label": money(booking.total_price),
            "dp_percentage": booking.dp_percentage,
            "dp_amount": float(booking.dp_amount or 0),
            "dp_amount_label": money(booking.dp_amount),
            "remaining_amount": float(booking.remaining_amount or 0),
            "remaining_amount_label": money(booking.remaining_amount),
            "paid_amount": paid_amount,
            "paid_amount_label": money(paid_amount),
            "is_fully_paid": paid_amount >= total_price,
            "can_be_cancelled": can_be_cancelled,
            "next_payment_type": next_payment_type,
            "payments": [payment_dict(payment) for payment in payments],
            "status_histories": [
                status_history_dict(history) for history in (booking.status_histories or [])
            ],
            "payment_instructions": {
                "bank": {
                    "name": app_settings.bank_name,
                    "account_number": app_settings.bank_account_number,
                    "account_name": app_settings.bank_account_name,
                },
                "dp_amount": float(booking.dp_amount or 0),
                "remaining_amount": float(booking.remaining_amount or 0),
            },
            "created_at": iso(booking.created_at),
        }
    )

    return payload


def app_setting_public(app_settings: AppSetting) -> dict[str, Any]:
    return {
        "company_name": app_settings.company_name,
        "tagline": app_settings.tagline,
        "description": app_settings.description,
        "logo_url": storage_url(app_settings.logo_path),
        "hero_url": storage_url(app_settings.hero_path),
        "whatsapp": app_settings.whatsapp,
        "instagram": app_settings.instagram,
        "address": app_settings.address,
        "accent_color": app_settings.accent_color,
        "dp_percentage": app_settings.dp_percentage,
        "bank": {
            "name": app_settings.bank_name,
            "account_number": app_settings.bank_account_number,
            "account_name": app_settings.bank_account_name,
        },
    }


def app_setting_admin(app_settings: AppSetting) -> dict[str, Any]:
    return {
        **app_setting_public(app_settings),
        "bank_name": app_settings.bank_name,
        "bank_account_number": app_settings.bank_account_number,
        "bank_account_name": app_settings.bank_account_name,
        "logo_path": app_settings.logo_path,
        "hero_path": app_settings.hero_path,
    }


def decimal_value(value: Any) -> Decimal:
    if isinstance(value, Decimal):
        return value
    return Decimal(str(value or 0))
