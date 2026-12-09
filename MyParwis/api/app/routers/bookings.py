from __future__ import annotations

from fastapi import APIRouter, Depends, File, Form, UploadFile
from fastapi.responses import JSONResponse
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..errors import ApiError
from ..models import Booking, Payment, User
from ..schemas import BookingPayload
from ..security import get_current_user
from ..serializers import booking_dict, payment_dict
from ..services.bookings import BookingService, load_booking, load_bookings
from ..services.midtrans import MidtransService
from ..services.settings import current_settings

router = APIRouter(tags=["bookings"])


def _owned_booking(db: Session, code: str, user: User) -> Booking:
    row = db.scalar(select(Booking).where(Booking.code == code))
    if row is None:
        raise ApiError(404, "Pesanan tidak ditemukan.")
    if row.user_id != user.id:
        raise ApiError(403, "Pesanan ini bukan milik Anda.")
    return load_booking(db, row.id)


@router.get("/bookings")
def list_bookings(
    status: str | None = None,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    query = select(Booking).where(Booking.user_id == user.id)
    if status:
        query = query.where(Booking.status == status)
    bookings = load_bookings(db, query.order_by(Booking.created_at.desc(), Booking.id.desc()))
    return {"data": [booking_dict(booking, current_settings(db)) for booking in bookings]}


@router.post("/bookings", status_code=201)
def create_booking(
    payload: BookingPayload,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    booking = BookingService(db).create(user, payload.model_dump())
    return {"data": booking_dict(booking, current_settings(db))}


@router.get("/bookings/{code}")
def show_booking(
    code: str,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    booking = _owned_booking(db, code, user)
    return {"data": booking_dict(booking, current_settings(db))}


@router.post("/bookings/{code}/cancel")
def cancel_booking(
    code: str,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    booking = _owned_booking(db, code, user)
    booking = BookingService(db).cancel(booking, user.id)
    return {"data": booking_dict(booking, current_settings(db))}


@router.post("/bookings/{code}/payments", status_code=201)
async def store_payment(
    code: str,
    type: str = Form(...),
    proof: UploadFile = File(...),
    note: str | None = Form(default=None),
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    booking = _owned_booking(db, code, user)

    if type not in {Payment.TYPE_DP, Payment.TYPE_SETTLEMENT}:
        message = "Jenis pembayaran tidak valid."
        raise ApiError(422, message, {"type": [message]})

    if note is not None and len(note) > 500:
        message = "Catatan maksimal 500 karakter."
        raise ApiError(422, message, {"note": [message]})

    data = await proof.read()
    payment = BookingService(db).register_payment(
        booking,
        type,
        proof_bytes=data,
        filename=proof.filename,
        content_type=proof.content_type,
        note=note,
        changed_by=user.id,
    )

    booking = load_booking(db, booking.id)
    return {
        "message": "Bukti pembayaran berhasil diunggah. Menunggu verifikasi admin.",
        "data": {
            "payment": payment_dict(payment),
            "booking": booking_dict(booking, current_settings(db)),
        },
    }


@router.post("/bookings/{code}/payments/snap")
def create_snap(
    code: str,
    payload: dict,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    booking = _owned_booking(db, code, user)
    payment_type = str(payload.get("type") or "").strip()

    if payment_type not in {Payment.TYPE_DP, Payment.TYPE_SETTLEMENT}:
        message = "Jenis pembayaran tidak valid."
        raise ApiError(422, message, {"type": [message]})

    midtrans = MidtransService(db)

    pending = db.scalar(
        select(Payment)
        .where(
            Payment.booking_id == booking.id,
            Payment.type == payment_type,
            Payment.status == Payment.STATUS_UNVERIFIED,
        )
        .order_by(Payment.id.desc())
    )

    if pending is not None and not pending.is_midtrans:
        return JSONResponse(
            status_code=422,
            content={
                "message": "Bukti transfer sedang menunggu verifikasi admin.",
                "data": {
                    "provider": Payment.PROVIDER_MIDTRANS,
                    "mode": midtrans.mode,
                    "configured": midtrans.is_configured,
                    "payment": payment_dict(pending),
                },
            },
        )

    if pending is not None and pending.snap_redirect_url:
        return _snap_response(
            db, booking, pending, midtrans, reused=True
        )

    # Validate the amount before calling the gateway.
    BookingService(db).payment_amount(booking, payment_type)

    if midtrans.is_configured:
        snap = midtrans.create_snap_transaction(
            booking, payment_type, booking.dp_amount if payment_type == Payment.TYPE_DP else booking.remaining_amount
        )
    else:
        snap = midtrans.simulated_snap(booking, payment_type)

    payment = BookingService(db).start_midtrans_payment(
        booking, payment_type, snap, user.id
    )
    return _snap_response(db, booking, payment, midtrans, reused=False)


@router.post("/bookings/{code}/payments/{payment_id}/simulate")
def simulate_payment(
    code: str,
    payment_id: int,
    payload: dict | None = None,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    booking = _owned_booking(db, code, user)
    payment = db.get(Payment, payment_id)

    if payment is None or payment.booking_id != booking.id:
        raise ApiError(404, "Transaksi tidak ditemukan.")
    if not payment.is_midtrans:
        raise ApiError(422, "Transaksi ini bukan pembayaran Midtrans.")

    midtrans = MidtransService(db)
    if midtrans.is_configured:
        raise ApiError(422, "Simulasi tidak tersedia karena Midtrans sudah dikonfigurasi.")

    method = str((payload or {}).get("method") or "").strip().upper()
    reference = "SIMULASI" if not method else f"SIMULASI {method}"
    payment = midtrans.mark_paid(payment, reference)

    booking = load_booking(db, booking.id)
    return {
        "message": "Simulasi pembayaran Midtrans berhasil.",
        "data": {
            "payment": payment_dict(payment),
            "booking": booking_dict(booking, current_settings(db)),
        },
    }


@router.post("/bookings/{code}/payments/{payment_id}/sync")
def sync_payment(
    code: str,
    payment_id: int,
    db: Session = Depends(get_db),
    user: User = Depends(get_current_user),
):
    """Sinkronkan status transaksi Midtrans setelah pengguna menutup Snap.

    Webhook tetap jalur utama, tetapi endpoint ini membuat status tetap benar
    ketika server lokal tidak dapat menerima notifikasi dari Midtrans.
    """
    booking = _owned_booking(db, code, user)
    payment = db.get(Payment, payment_id)

    if payment is None or payment.booking_id != booking.id:
        raise ApiError(404, "Transaksi tidak ditemukan.")
    if not payment.is_midtrans:
        raise ApiError(422, "Transaksi ini bukan pembayaran Midtrans.")

    midtrans = MidtransService(db)
    if not midtrans.is_configured:
        raise ApiError(422, "Sinkronisasi hanya tersedia saat Midtrans dikonfigurasi.")

    payment = midtrans.sync_payment(payment)
    booking = load_booking(db, booking.id)

    return {
        "message": (
            "Pembayaran Midtrans sudah lunas."
            if payment.status == Payment.STATUS_APPROVED
            else "Status pembayaran Midtrans diperbarui."
        ),
        "data": {
            "payment": payment_dict(payment),
            "booking": booking_dict(booking, current_settings(db)),
        },
    }


def _snap_response(
    db: Session,
    booking: Booking,
    payment: Payment,
    midtrans: MidtransService,
    *,
    reused: bool,
) -> JSONResponse:
    app_settings = current_settings(db)
    booking = load_booking(db, booking.id)

    message = (
        "Transaksi Midtrans berhasil dibuat."
        if midtrans.is_configured
        else "Mode simulasi Midtrans aktif. Isi MIDTRANS_SERVER_KEY untuk transaksi nyata."
    )

    return JSONResponse(
        status_code=200 if reused else 201,
        content={
            "message": message,
            "data": {
                "provider": Payment.PROVIDER_MIDTRANS,
                "mode": midtrans.mode,
                "configured": midtrans.is_configured,
                "reused": reused,
                "snap_token": payment.snap_token,
                "redirect_url": payment.snap_redirect_url,
                "simulation": (
                    None
                    if midtrans.is_configured
                    else midtrans.simulation_payload(booking, payment, app_settings)
                ),
                "payment": payment_dict(payment),
                "booking": booking_dict(booking, app_settings),
            },
        },
    )
