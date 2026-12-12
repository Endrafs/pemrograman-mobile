from __future__ import annotations

from datetime import date, datetime

from fastapi import APIRouter, Depends, Query
from fastapi.responses import JSONResponse
from sqlalchemy import or_, select, text
from sqlalchemy.orm import Session, selectinload

from ..config import settings
from ..database import get_db
from ..errors import ApiError
from ..models import AppSetting, Bus, Destination
from ..serializers import app_setting_public, bus_dict, destination_dict
from ..services.bookings import BookingService
from ..services.settings import current_settings

router = APIRouter(tags=["public"])


def _server_time() -> str:
    return datetime.now().astimezone().isoformat(timespec="seconds")


@router.get("/health")
def health(db: Session = Depends(get_db)):
    """Status API + koneksi database.

    Dipakai aplikasi Flutter untuk membedakan "API mati" (jaringan gagal)
    dari "API hidup tetapi database mati" (HTTP 503), sesuai modul praktikum.
    """
    now = _server_time()

    try:
        # MySQL membalas SELECT VERSION(); SQLite (dipakai unit test) tidak
        # punya fungsi ini, jadi cukup pastikan koneksi hidup.
        db.execute(text("SELECT 1"))
        try:
            mysql_version = db.execute(text("SELECT VERSION()")).scalar()
        except Exception:  # noqa: BLE001 - SQLite dan server lain
            mysql_version = None
    except Exception as exception:  # noqa: BLE001 - health must never crash
        return JSONResponse(
            status_code=503,
            content={
                "status": "error",
                "app": settings.app_name,
                "waktu_server": now,
                "time": now,
                "database": "error",
                "mysql_version": None,
                "midtrans_mode": settings.midtrans_mode,
                "midtrans_configured": settings.midtrans_configured,
                "midtrans_client_configured": settings.midtrans_client_configured,
                "message": str(exception),
            },
        )

    return {
        "status": "ok",
        "app": settings.app_name,
        "waktu_server": now,
        "time": now,
        "database": "connected",
        "mysql_version": mysql_version,
        "midtrans_mode": settings.midtrans_mode,
        "midtrans_configured": settings.midtrans_configured,
        "midtrans_client_configured": settings.midtrans_client_configured,
    }


@router.get("/settings")
def show_settings(db: Session = Depends(get_db)):
    settings_row = current_settings(db)
    db.commit()
    return {"data": app_setting_public(settings_row)}


@router.get("/buses")
def list_buses(
    search: str | None = None,
    category: str | None = None,
    min_capacity: int | None = Query(default=None, ge=0),
    max_capacity: int | None = Query(default=None, ge=0),
    min_price: float | None = Query(default=None, ge=0),
    max_price: float | None = Query(default=None, ge=0),
    db: Session = Depends(get_db),
):
    query = (
        select(Bus)
        .options(selectinload(Bus.photos))
        .where(Bus.status == Bus.STATUS_ACTIVE)
    )

    if search and search.strip():
        pattern = f"%{search.strip()}%"
        query = query.where(
            or_(
                Bus.name.ilike(pattern),
                Bus.plate_number.ilike(pattern),
                Bus.address.ilike(pattern),
            )
        )
    if category:
        query = query.where(Bus.category == category)
    if min_capacity is not None:
        query = query.where(Bus.capacity >= min_capacity)
    if max_capacity is not None:
        query = query.where(Bus.capacity <= max_capacity)
    if min_price is not None:
        query = query.where(Bus.price_per_day >= min_price)
    if max_price is not None:
        query = query.where(Bus.price_per_day <= max_price)

    buses = db.scalars(query.order_by(Bus.sort_order, Bus.name)).all()
    return {"data": [bus_dict(bus) for bus in buses]}


@router.get("/buses/{bus_id}")
def show_bus(bus_id: int, db: Session = Depends(get_db)):
    bus = db.scalar(
        select(Bus).options(selectinload(Bus.photos)).where(Bus.id == bus_id)
    )
    if bus is None or bus.status != Bus.STATUS_ACTIVE:
        raise ApiError(404, "PO Bus tidak ditemukan.")
    return {"data": bus_dict(bus)}


@router.get("/buses/{bus_id}/availability")
def bus_availability(
    bus_id: int,
    start_date: date,
    end_date: date,
    db: Session = Depends(get_db),
):
    bus = db.get(Bus, bus_id)
    if bus is None or bus.status != Bus.STATUS_ACTIVE:
        raise ApiError(404, "PO Bus tidak ditemukan.")

    if end_date < start_date:
        message = "Tanggal selesai tidak boleh sebelum tanggal mulai."
        raise ApiError(422, message, {"end_date": [message]})

    service = BookingService(db)
    summary = service.availability_summary(bus, start_date, end_date)
    return {
        "data": {
            "bus_id": bus.id,
            "start_date": start_date.isoformat(),
            "end_date": end_date.isoformat(),
            "days": (end_date - start_date).days + 1,
            **summary,
        }
    }


@router.get("/destinations")
def list_destinations(db: Session = Depends(get_db)):
    destinations = db.scalars(
        select(Destination)
        .where(Destination.is_active.is_(True))
        .order_by(Destination.name)
    ).all()
    return {"data": [destination_dict(destination) for destination in destinations]}
