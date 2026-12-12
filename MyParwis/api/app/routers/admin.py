from __future__ import annotations

import re
from datetime import datetime

from fastapi import APIRouter, Depends, File, Form, UploadFile
from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session, selectinload

from ..database import get_db
from ..errors import ApiError
from ..models import AppSetting, Booking, Bus, BusPhoto, Payment, User
from ..schemas import BusPayload, RequiredNotePayload, SettingsPayload
from ..security import get_admin_user
from ..serializers import (
    app_setting_admin,
    booking_dict,
    bus_dict,
    payment_dict,
)
from ..services.bookings import BookingService, load_booking, load_bookings
from ..services.settings import current_settings
from ..services.storage import delete_file, save_upload, save_video_upload
from ..services.video_importer import import_bus_video

router = APIRouter(prefix="/admin", tags=["admin"], dependencies=[Depends(get_admin_user)])


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
def _booking_query():
    return select(Booking)


def _load_bus(db: Session, bus_id: int) -> Bus:
    bus = db.scalar(
        select(Bus)
        .options(selectinload(Bus.photos))
        .where(Bus.id == bus_id)
        .execution_options(populate_existing=True)
    )
    if bus is None:
        raise ApiError(404, "PO Bus tidak ditemukan.")
    return bus


def _slugify(value: str) -> str:
    slug = re.sub(r"[^a-z0-9]+", "-", value.lower()).strip("-")
    return slug or "armada"


def _unique_slug(db: Session, name: str, ignore_id: int | None = None) -> str:
    base = _slugify(name)
    candidate = base
    counter = 2
    while True:
        query = select(Bus.id).where(Bus.slug == candidate)
        if ignore_id is not None:
            query = query.where(Bus.id != ignore_id)
        if db.scalar(query) is None:
            return candidate
        candidate = f"{base}-{counter}"
        counter += 1


def _bus_values(payload: BusPayload) -> dict:
    if payload.category not in Bus.category_labels():
        message = "Kategori PO Bus tidak valid."
        raise ApiError(422, message, {"category": [message]})
    if payload.status not in Bus.status_labels():
        message = "Status PO Bus tidak valid."
        raise ApiError(422, message, {"status": [message]})

    return {
        "name": payload.name.strip(),
        "plate_number": (payload.plate_number.strip() if payload.plate_number else None),
        "category": payload.category,
        "capacity": payload.capacity,
        "unit_count": payload.unit_count or 1,
        "facilities": [
            str(facility).strip()
            for facility in (payload.facilities or [])
            if str(facility).strip()
        ],
        "description": _optional_text(payload.description),
        "address": _optional_text(payload.address),
        "whatsapp": _optional_text(payload.whatsapp),
        "instagram": _optional_text(payload.instagram),
        "email": _optional_text(payload.email),
        "facebook": _optional_text(payload.facebook),
        "official_link": _optional_text(payload.official_link),
        "video_url": _optional_text(payload.video_url),
        "terms": _optional_text(payload.terms),
        "payment_terms": _optional_text(payload.payment_terms),
        "price_per_day": payload.price_per_day,
        "status": payload.status,
        "sort_order": payload.sort_order or 0,
    }


def _optional_text(value: str | None) -> str | None:
    if value is None:
        return None
    cleaned = value.strip()
    return cleaned or None


def _payment_query():
    return select(Payment).options(
        selectinload(Payment.booking).selectinload(Booking.user),
        selectinload(Payment.booking).selectinload(Booking.bus),
        selectinload(Payment.verifier),
    )


# ---------------------------------------------------------------------------
# Dashboard
# ---------------------------------------------------------------------------
@router.get("/dashboard")
def dashboard(db: Session = Depends(get_db)):
    stats = {
        "total_bookings": db.scalar(select(func.count()).select_from(Booking)) or 0,
        "active_bookings": db.scalar(
            select(func.count())
            .select_from(Booking)
            .where(Booking.status.in_(Booking.BLOCKING_STATUSES))
        )
        or 0,
        "pending_payments": db.scalar(
            select(func.count())
            .select_from(Payment)
            .where(Payment.status == Payment.STATUS_UNVERIFIED)
        )
        or 0,
        "revenue": float(
            db.scalar(
                select(func.coalesce(func.sum(Payment.amount), 0)).where(
                    Payment.status == Payment.STATUS_APPROVED
                )
            )
            or 0
        ),
        "total_buses": db.scalar(select(func.count()).select_from(Bus)) or 0,
        "active_buses": db.scalar(
            select(func.count()).select_from(Bus).where(Bus.status == Bus.STATUS_ACTIVE)
        )
        or 0,
        "maintenance_buses": db.scalar(
            select(func.count())
            .select_from(Bus)
            .where(Bus.status == Bus.STATUS_MAINTENANCE)
        )
        or 0,
        "inactive_buses": db.scalar(
            select(func.count()).select_from(Bus).where(Bus.status == Bus.STATUS_INACTIVE)
        )
        or 0,
        "total_customers": db.scalar(
            select(func.count()).select_from(User).where(User.role == User.ROLE_CUSTOMER)
        )
        or 0,
    }

    recent_bookings = load_bookings(
        db, _booking_query().order_by(Booking.created_at.desc(), Booking.id.desc()).limit(5)
    )
    pending_payments = db.scalars(
        _payment_query()
        .where(Payment.status == Payment.STATUS_UNVERIFIED)
        .order_by(Payment.created_at.desc(), Payment.id.desc())
        .limit(5)
    ).all()
    settings_row = current_settings(db)

    return {
        "data": {
            "stats": stats,
            "recent_bookings": [
                booking_dict(booking, settings_row, include_customer=True)
                for booking in recent_bookings
            ],
            "pending_payments": [
                payment_dict(payment, include_booking=True) for payment in pending_payments
            ],
        }
    }


# ---------------------------------------------------------------------------
# Bookings
# ---------------------------------------------------------------------------
@router.get("/bookings")
def admin_bookings(
    status: str | None = None,
    search: str | None = None,
    db: Session = Depends(get_db),
):
    query = _booking_query()

    if status:
        query = query.where(Booking.status == status)

    if search and search.strip():
        pattern = f"%{search.strip()}%"
        query = query.where(
            or_(
                Booking.code.ilike(pattern),
                Booking.user.has(User.name.ilike(pattern)),
                Booking.bus.has(Bus.name.ilike(pattern)),
            )
        )

    bookings = load_bookings(
        db, query.order_by(Booking.created_at.desc(), Booking.id.desc())
    )
    settings_row = current_settings(db)
    return {
        "data": [
            booking_dict(booking, settings_row, include_customer=True)
            for booking in bookings
        ]
    }


@router.get("/bookings/{code}")
def admin_show_booking(code: str, db: Session = Depends(get_db)):
    row = db.scalar(select(Booking).where(Booking.code == code))
    if row is None:
        raise ApiError(404, "Pesanan tidak ditemukan.")
    booking = load_booking(db, row.id)
    return {"data": booking_dict(booking, current_settings(db), include_customer=True)}


@router.post("/bookings/{code}/confirm")
def admin_confirm_booking(
    code: str,
    db: Session = Depends(get_db),
    admin: User = Depends(get_admin_user),
):
    booking = _admin_booking(db, code)
    if booking.status not in {Booking.STATUS_PENDING, Booking.STATUS_WAITING_VERIFICATION}:
        raise ApiError(422, "Pesanan dengan status ini tidak dapat dikonfirmasi.")

    BookingService(db).transition_to(
        booking, Booking.STATUS_CONFIRMED, "Pesanan dikonfirmasi admin.", admin.id
    )
    db.commit()
    booking = load_booking(db, booking.id)
    return {"data": booking_dict(booking, current_settings(db), include_customer=True)}


@router.post("/bookings/{code}/start-trip")
def admin_start_trip(
    code: str,
    db: Session = Depends(get_db),
    admin: User = Depends(get_admin_user),
):
    booking = _admin_booking(db, code)
    if booking.status != Booking.STATUS_CONFIRMED:
        raise ApiError(422, "Hanya pesanan yang sudah dikonfirmasi yang dapat dimulai.")

    BookingService(db).transition_to(
        booking, Booking.STATUS_ON_TRIP, "Perjalanan dimulai.", admin.id
    )
    db.commit()
    booking = load_booking(db, booking.id)
    return {"data": booking_dict(booking, current_settings(db), include_customer=True)}


@router.post("/bookings/{code}/complete")
def admin_complete_booking(
    code: str,
    db: Session = Depends(get_db),
    admin: User = Depends(get_admin_user),
):
    booking = _admin_booking(db, code)
    if booking.status != Booking.STATUS_ON_TRIP:
        raise ApiError(422, "Hanya pesanan yang sedang berjalan yang dapat diselesaikan.")

    BookingService(db).transition_to(
        booking, Booking.STATUS_COMPLETED, "Perjalanan selesai.", admin.id
    )
    db.commit()
    booking = load_booking(db, booking.id)
    return {"data": booking_dict(booking, current_settings(db), include_customer=True)}


@router.post("/bookings/{code}/cancel")
def admin_cancel_booking(
    code: str,
    payload: dict | None = None,
    db: Session = Depends(get_db),
    admin: User = Depends(get_admin_user),
):
    booking = _admin_booking(db, code)
    service = BookingService(db)
    if not service._can_be_cancelled(booking):
        raise ApiError(422, "Pesanan dengan status ini tidak dapat dibatalkan.")

    note = str((payload or {}).get("note") or "").strip()
    if len(note) > 500:
        message = "Catatan maksimal 500 karakter."
        raise ApiError(422, message, {"note": [message]})

    service.transition_to(
        booking,
        Booking.STATUS_CANCELLED,
        f"Dibatalkan admin: {note}" if note else "Pesanan dibatalkan admin.",
        admin.id,
    )
    db.commit()
    booking = load_booking(db, booking.id)
    return {"data": booking_dict(booking, current_settings(db), include_customer=True)}


def _admin_booking(db: Session, code: str) -> Booking:
    row = db.scalar(select(Booking).where(Booking.code == code))
    if row is None:
        raise ApiError(404, "Pesanan tidak ditemukan.")
    return load_booking(db, row.id)


# ---------------------------------------------------------------------------
# Payments
# ---------------------------------------------------------------------------
@router.get("/payments")
def admin_payments(
    status: str | None = None,
    type: str | None = None,
    search: str | None = None,
    db: Session = Depends(get_db),
):
    query = _payment_query()

    if status:
        query = query.where(Payment.status == status)
    if type:
        query = query.where(Payment.type == type)
    if search and search.strip():
        pattern = f"%{search.strip()}%"
        query = query.where(
            Payment.booking.has(
                or_(
                    Booking.code.ilike(pattern),
                    Booking.user.has(User.name.ilike(pattern)),
                )
            )
        )

    payments = db.scalars(
        query.order_by(Payment.created_at.desc(), Payment.id.desc())
    ).all()
    return {
        "data": [payment_dict(payment, include_booking=True) for payment in payments]
    }


@router.post("/payments/{payment_id}/approve")
def admin_approve_payment(
    payment_id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(get_admin_user),
):
    payment = db.get(Payment, payment_id)
    if payment is None:
        raise ApiError(404, "Pembayaran tidak ditemukan.")
    if payment.status != Payment.STATUS_UNVERIFIED:
        raise ApiError(422, "Pembayaran ini sudah diproses.")

    payment = BookingService(db).approve_payment(payment, admin)
    payment = db.scalar(_payment_query().where(Payment.id == payment.id))
    return {"data": payment_dict(payment, include_booking=True)}


@router.post("/payments/{payment_id}/reject")
def admin_reject_payment(
    payment_id: int,
    payload: RequiredNotePayload,
    db: Session = Depends(get_db),
    admin: User = Depends(get_admin_user),
):
    payment = db.get(Payment, payment_id)
    if payment is None:
        raise ApiError(404, "Pembayaran tidak ditemukan.")
    if payment.status != Payment.STATUS_UNVERIFIED:
        raise ApiError(422, "Pembayaran ini sudah diproses.")

    payment = BookingService(db).reject_payment(payment, admin, payload.note)
    payment = db.scalar(_payment_query().where(Payment.id == payment.id))
    return {"data": payment_dict(payment, include_booking=True)}


# ---------------------------------------------------------------------------
# Buses
# ---------------------------------------------------------------------------
@router.get("/buses")
def admin_buses(db: Session = Depends(get_db)):
    buses = db.scalars(
        select(Bus).options(selectinload(Bus.photos)).order_by(Bus.sort_order, Bus.name)
    ).all()
    return {"data": [bus_dict(bus) for bus in buses]}


@router.post("/buses", status_code=201)
def admin_store_bus(payload: BusPayload, db: Session = Depends(get_db)):
    values = _bus_values(payload)
    bus = Bus(**values, slug=_unique_slug(db, values["name"]))
    db.add(bus)
    db.commit()

    # Unduh tautan Drive/MP4 ke penyimpanan lokal agar hero dapat diputar
    # otomatis tanpa tombol play.
    if import_bus_video(bus):
        db.commit()

    return {"data": bus_dict(_load_bus(db, bus.id))}


@router.put("/buses/{bus_id}")
def admin_update_bus(
    bus_id: int, payload: BusPayload, db: Session = Depends(get_db)
):
    bus = _load_bus(db, bus_id)
    previous_video_url = bus.video_url
    values = _bus_values(payload)
    for field, value in values.items():
        setattr(bus, field, value)
    bus.updated_at = datetime.utcnow()
    db.commit()

    if values["video_url"] and (
        values["video_url"] != previous_video_url or not bus.video_path
    ):
        if import_bus_video(bus, replace=values["video_url"] != previous_video_url):
            db.commit()

    return {"data": bus_dict(_load_bus(db, bus.id))}


@router.delete("/buses/{bus_id}")
def admin_destroy_bus(bus_id: int, db: Session = Depends(get_db)):
    bus = _load_bus(db, bus_id)
    if db.scalar(select(Booking.id).where(Booking.bus_id == bus.id).limit(1)) is not None:
        raise ApiError(
            422,
            "PO Bus memiliki riwayat pesanan. Ubah status menjadi nonaktif.",
        )

    for photo in list(bus.photos):
        delete_file(photo.path)
    delete_file(bus.video_path)
    delete_file(bus.logo_path)
    db.delete(bus)
    db.commit()
    return {"message": "PO Bus berhasil dihapus."}


@router.post("/buses/{bus_id}/photos", status_code=201)
async def admin_store_bus_photo(
    bus_id: int,
    photo: UploadFile = File(...),
    is_primary: bool = Form(default=False),
    db: Session = Depends(get_db),
):
    bus = _load_bus(db, bus_id)
    data = await photo.read()

    path = save_upload(
        data,
        filename=photo.filename,
        content_type=photo.content_type,
        folder="bus-photos",
        field_label="Foto PO Bus",
    )

    make_primary = is_primary or not bus.photos
    if make_primary:
        for existing in bus.photos:
            existing.is_primary = False

    sort_order = max((item.sort_order or 0) for item in bus.photos) + 1 if bus.photos else 1
    db.add(
        BusPhoto(
            bus_id=bus.id,
            path=path,
            is_primary=make_primary,
            sort_order=sort_order,
        )
    )
    db.commit()
    return {"data": bus_dict(_load_bus(db, bus.id))}


@router.delete("/buses/{bus_id}/photos/{photo_id}")
def admin_destroy_bus_photo(
    bus_id: int, photo_id: int, db: Session = Depends(get_db)
):
    bus = _load_bus(db, bus_id)
    photo = db.get(BusPhoto, photo_id)
    if photo is None or photo.bus_id != bus.id:
        raise ApiError(422, "Foto tidak termasuk PO Bus ini.")

    was_primary = photo.is_primary
    delete_file(photo.path)
    db.delete(photo)
    db.flush()

    if was_primary:
        remaining = db.scalars(
            select(BusPhoto)
            .where(BusPhoto.bus_id == bus.id)
            .order_by(BusPhoto.sort_order)
        ).first()
        if remaining is not None:
            remaining.is_primary = True

    db.commit()
    return {"data": bus_dict(_load_bus(db, bus.id))}


@router.post("/buses/{bus_id}/photos/{photo_id}/primary")
def admin_primary_bus_photo(
    bus_id: int, photo_id: int, db: Session = Depends(get_db)
):
    bus = _load_bus(db, bus_id)
    photo = db.get(BusPhoto, photo_id)
    if photo is None or photo.bus_id != bus.id:
        raise ApiError(422, "Foto tidak termasuk PO Bus ini.")

    for existing in bus.photos:
        existing.is_primary = False
    photo.is_primary = True
    db.commit()
    return {"data": bus_dict(_load_bus(db, bus.id))}


@router.post("/buses/{bus_id}/video", status_code=201)
async def admin_store_bus_video(
    bus_id: int,
    video: UploadFile = File(...),
    db: Session = Depends(get_db),
):
    bus = _load_bus(db, bus_id)
    data = await video.read()

    path = save_video_upload(
        data,
        filename=video.filename,
        content_type=video.content_type,
        folder="bus-videos",
        field_label="Video PO Bus",
    )

    delete_file(bus.video_path)
    bus.video_path = path
    bus.updated_at = datetime.utcnow()
    db.commit()
    return {"data": bus_dict(_load_bus(db, bus.id))}


@router.delete("/buses/{bus_id}/video")
def admin_destroy_bus_video(bus_id: int, db: Session = Depends(get_db)):
    bus = _load_bus(db, bus_id)
    delete_file(bus.video_path)
    bus.video_path = None
    bus.updated_at = datetime.utcnow()
    db.commit()
    return {"data": bus_dict(_load_bus(db, bus.id))}


@router.post("/buses/{bus_id}/logo", status_code=201)
async def admin_store_bus_logo(
    bus_id: int,
    logo: UploadFile = File(...),
    db: Session = Depends(get_db),
):
    bus = _load_bus(db, bus_id)
    data = await logo.read()

    path = save_upload(
        data,
        filename=logo.filename,
        content_type=logo.content_type,
        folder="bus-logos",
        field_label="Logo PO Bus",
    )

    delete_file(bus.logo_path)
    bus.logo_path = path
    bus.updated_at = datetime.utcnow()
    db.commit()
    return {"data": bus_dict(_load_bus(db, bus.id))}


@router.delete("/buses/{bus_id}/logo")
def admin_destroy_bus_logo(bus_id: int, db: Session = Depends(get_db)):
    bus = _load_bus(db, bus_id)
    delete_file(bus.logo_path)
    bus.logo_path = None
    bus.updated_at = datetime.utcnow()
    db.commit()
    return {"data": bus_dict(_load_bus(db, bus.id))}


# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------
@router.get("/settings")
def admin_settings(db: Session = Depends(get_db)):
    settings_row = current_settings(db)
    db.commit()
    return {"data": app_setting_admin(settings_row)}


@router.put("/settings")
def admin_update_settings(
    payload: SettingsPayload, db: Session = Depends(get_db)
):
    settings_row = current_settings(db)
    for field, value in payload.model_dump().items():
        setattr(settings_row, field, value)
    settings_row.updated_at = datetime.utcnow()
    db.commit()
    db.refresh(settings_row)
    return {
        "message": "Pengaturan berhasil disimpan.",
        "data": app_setting_admin(settings_row),
    }
