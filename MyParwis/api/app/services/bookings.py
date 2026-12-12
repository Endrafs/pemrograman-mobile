from __future__ import annotations

import random
import string
from datetime import date, datetime
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from ..errors import ApiError
from ..models import Booking, BookingStatusHistory, Bus, Destination, Payment, User
from .settings import current_settings
from .storage import save_upload


def load_booking(db: Session, booking_id: int) -> Booking:
    booking = db.scalar(
        select(Booking)
        .options(
            selectinload(Booking.user),
            selectinload(Booking.bus).selectinload(Bus.photos),
            selectinload(Booking.destination),
            selectinload(Booking.payments),
            selectinload(Booking.status_histories),
        )
        .where(Booking.id == booking_id)
    )
    if booking is None:
        raise ApiError(404, "Pesanan tidak ditemukan.")
    return booking


def load_bookings(db: Session, query) -> list[Booking]:
    return list(
        db.scalars(
            query.options(
                selectinload(Booking.user),
                selectinload(Booking.bus).selectinload(Bus.photos),
                selectinload(Booking.destination),
                selectinload(Booking.payments),
                selectinload(Booking.status_histories),
            )
        ).all()
    )


class BookingService:
    def __init__(self, db: Session) -> None:
        self.db = db

    # ------------------------------------------------------------------
    # Availability
    # ------------------------------------------------------------------
    def overlapping_booking_count(
        self,
        bus: Bus,
        start: date,
        end: date,
        ignore_booking_id: int | None = None,
    ) -> int:
        query = select(Booking.id).where(
            Booking.bus_id == bus.id,
            Booking.status.in_(Booking.BLOCKING_STATUSES),
            Booking.start_date <= end,
            Booking.end_date >= start,
        )
        if ignore_booking_id is not None:
            query = query.where(Booking.id != ignore_booking_id)
        return len(self.db.scalars(query).all())

    def availability_summary(self, bus: Bus, start: date, end: date) -> dict[str, int | bool]:
        unit_count = max(int(bus.unit_count or 1), 1)
        booked_units = self.overlapping_booking_count(bus, start, end)
        available_units = max(unit_count - booked_units, 0)
        return {
            "unit_count": unit_count,
            "booked_units": booked_units,
            "available_units": available_units,
            "available": available_units > 0,
        }

    def is_bus_available(
        self,
        bus: Bus,
        start: date,
        end: date,
        ignore_booking_id: int | None = None,
    ) -> bool:
        unit_count = max(int(bus.unit_count or 1), 1)
        return self.overlapping_booking_count(bus, start, end, ignore_booking_id) < unit_count

    # ------------------------------------------------------------------
    # Create / cancel
    # ------------------------------------------------------------------
    def create(self, user: User, data: dict[str, Any]) -> Booking:
        bus = self.db.get(Bus, data["bus_id"])
        if bus is None or bus.status != Bus.STATUS_ACTIVE:
            raise ApiError(
                422,
                "PO Bus tidak tersedia atau sedang tidak aktif.",
                {"bus_id": ["PO Bus tidak tersedia atau sedang tidak aktif."]},
            )

        destination = None
        if data.get("destination_id"):
            destination = self.db.get(Destination, data["destination_id"])
            if destination is None or not destination.is_active:
                raise ApiError(
                    422,
                    "Tujuan tidak tersedia.",
                    {"destination_id": ["Tujuan tidak tersedia."]},
                )

        start = data["start_date"]
        end = data["end_date"]

        if start < date.today():
            raise ApiError(
                422,
                "Tanggal mulai tidak boleh di masa lalu.",
                {"start_date": ["Tanggal mulai tidak boleh di masa lalu."]},
            )

        if end < start:
            raise ApiError(
                422,
                "Tanggal selesai tidak boleh sebelum tanggal mulai.",
                {"end_date": ["Tanggal selesai tidak boleh sebelum tanggal mulai."]},
            )

        if not self.is_bus_available(bus, start, end):
            message = (
                "PO Bus sudah dipesan penuh pada rentang tanggal tersebut. "
                "Pilih tanggal atau armada lain."
            )
            raise ApiError(422, message, {"start_date": [message]})

        days = (end - start).days + 1
        unit_price = float(bus.price_per_day or 0)
        destination_fee = float(destination.additional_price or 0) if destination else 0.0
        total_price = round(unit_price * days + destination_fee, 2)
        dp_percentage = int(current_settings(self.db).dp_percentage)
        dp_amount = round(total_price * dp_percentage / 100, 2)
        now = datetime.utcnow()

        booking = Booking(
            code=self.generate_code(),
            user_id=user.id,
            bus_id=bus.id,
            destination_id=destination.id if destination else None,
            start_date=start,
            end_date=end,
            pickup_point=str(data["pickup_point"]).strip(),
            notes=(str(data["notes"]).strip() if data.get("notes") else None),
            days=days,
            unit_price=unit_price,
            destination_fee=destination_fee,
            total_price=total_price,
            dp_percentage=dp_percentage,
            dp_amount=dp_amount,
            remaining_amount=round(total_price - dp_amount, 2),
            status=Booking.STATUS_PENDING,
            created_at=now,
            updated_at=now,
        )
        self.db.add(booking)
        self.db.flush()

        self.db.add(
            BookingStatusHistory(
                booking_id=booking.id,
                status=Booking.STATUS_PENDING,
                note="Pesanan dibuat, menunggu pembayaran DP.",
                changed_by=user.id,
                created_at=now,
                updated_at=now,
            )
        )
        self.db.commit()
        return load_booking(self.db, booking.id)

    def cancel(
        self,
        booking: Booking,
        changed_by: int | None = None,
        note: str | None = None,
    ) -> Booking:
        if not self._can_be_cancelled(booking):
            raise ApiError(
                422,
                "Pesanan dengan status ini tidak dapat dibatalkan.",
                {"status": ["Pesanan dengan status ini tidak dapat dibatalkan."]},
            )

        self.transition_to(
            booking,
            Booking.STATUS_CANCELLED,
            note or "Pesanan dibatalkan oleh pelanggan.",
            changed_by,
        )
        self.db.commit()
        return load_booking(self.db, booking.id)

    # ------------------------------------------------------------------
    # Payments
    # ------------------------------------------------------------------
    def payment_amount(self, booking: Booking, payment_type: str) -> float:
        if payment_type not in {Payment.TYPE_DP, Payment.TYPE_SETTLEMENT}:
            raise ApiError(
                422,
                "Jenis pembayaran tidak valid.",
                {"type": ["Jenis pembayaran tidak valid."]},
            )

        if booking.status not in {
            Booking.STATUS_PENDING,
            Booking.STATUS_WAITING_VERIFICATION,
            Booking.STATUS_CONFIRMED,
        }:
            message = "Pembayaran tidak dapat dilakukan untuk status pesanan ini."
            raise ApiError(422, message, {"type": [message]})

        has_approved_dp = (
            self.db.scalar(
                select(Payment.id).where(
                    Payment.booking_id == booking.id,
                    Payment.type == Payment.TYPE_DP,
                    Payment.status == Payment.STATUS_APPROVED,
                )
            )
            is not None
        )

        if payment_type == Payment.TYPE_DP and has_approved_dp:
            message = "DP untuk pesanan ini sudah dibayar."
            raise ApiError(422, message, {"type": [message]})

        if payment_type == Payment.TYPE_SETTLEMENT and not has_approved_dp:
            message = "Pelunasan hanya dapat dibayar setelah DP disetujui admin."
            raise ApiError(422, message, {"type": [message]})

        amount = float(
            booking.dp_amount
            if payment_type == Payment.TYPE_DP
            else booking.remaining_amount
        )
        if amount <= 0:
            message = "Tidak ada tagihan yang perlu dibayar."
            raise ApiError(422, message, {"type": [message]})
        return amount

    def register_payment(
        self,
        booking: Booking,
        payment_type: str,
        *,
        proof_bytes: bytes,
        filename: str | None,
        content_type: str | None,
        note: str | None,
        changed_by: int,
    ) -> Payment:
        amount = self.payment_amount(booking, payment_type)

        pending = list(
            self.db.scalars(
                select(Payment).where(
                    Payment.booking_id == booking.id,
                    Payment.type == payment_type,
                    Payment.status == Payment.STATUS_UNVERIFIED,
                )
            ).all()
        )

        if any(not payment.is_midtrans for payment in pending):
            message = "Bukti pembayaran ini masih menunggu verifikasi admin."
            raise ApiError(422, message, {"type": [message]})

        for payment in pending:
            payment.status = Payment.STATUS_REJECTED
            payment.note = "Digantikan bukti transfer manual."
            payment.updated_at = datetime.utcnow()

        path = save_upload(
            proof_bytes,
            filename=filename,
            content_type=content_type,
            folder="payment-proofs",
            field_label="Bukti transfer",
        )

        now = datetime.utcnow()
        payment = Payment(
            booking_id=booking.id,
            type=payment_type,
            amount=amount,
            provider=Payment.PROVIDER_MANUAL,
            proof_path=path,
            status=Payment.STATUS_UNVERIFIED,
            note=(note.strip() if note and note.strip() else None),
            created_at=now,
            updated_at=now,
        )
        self.db.add(payment)

        label = "DP" if payment_type == Payment.TYPE_DP else "pelunasan"
        self.transition_to(
            booking,
            Booking.STATUS_WAITING_VERIFICATION,
            f"Bukti pembayaran {label} diunggah, menunggu verifikasi admin.",
            changed_by,
        )

        self.db.commit()
        self.db.refresh(payment)
        return payment

    def start_midtrans_payment(
        self,
        booking: Booking,
        payment_type: str,
        snap: dict[str, str],
        changed_by: int,
    ) -> Payment:
        amount = self.payment_amount(booking, payment_type)

        pending = list(
            self.db.scalars(
                select(Payment).where(
                    Payment.booking_id == booking.id,
                    Payment.type == payment_type,
                    Payment.status == Payment.STATUS_UNVERIFIED,
                )
            ).all()
        )

        if any(not payment.is_midtrans for payment in pending):
            message = (
                "Bukti transfer sedang menunggu verifikasi admin. "
                "Tunggu verifikasi atau gunakan pembayaran online setelahnya."
            )
            raise ApiError(422, message, {"type": [message]})

        for payment in pending:
            payment.status = Payment.STATUS_REJECTED
            payment.note = "Digantikan transaksi Midtrans baru."
            payment.updated_at = datetime.utcnow()

        now = datetime.utcnow()
        payment = Payment(
            booking_id=booking.id,
            type=payment_type,
            amount=amount,
            provider=Payment.PROVIDER_MIDTRANS,
            provider_order_id=snap["order_id"],
            snap_token=snap["token"],
            snap_redirect_url=snap["redirect_url"],
            status=Payment.STATUS_UNVERIFIED,
            note="Menunggu pembayaran online Midtrans.",
            created_at=now,
            updated_at=now,
        )
        self.db.add(payment)
        self.db.commit()
        self.db.refresh(payment)
        return payment

    def approve_payment(self, payment: Payment, admin: User) -> Payment:
        now = datetime.utcnow()
        payment.status = Payment.STATUS_APPROVED
        payment.verified_by = admin.id
        payment.verified_at = now
        payment.updated_at = now
        self.db.flush()

        booking = payment.booking
        if payment.type == Payment.TYPE_DP:
            note = "Pembayaran DP diverifikasi admin."
        else:
            note = "Pelunasan diverifikasi admin. Pesanan siap berangkat."
        self.transition_to(booking, Booking.STATUS_CONFIRMED, note, admin.id)

        self.db.commit()
        self.db.refresh(payment)
        return payment

    def reject_payment(
        self, payment: Payment, admin: User, note: str | None = None
    ) -> Payment:
        now = datetime.utcnow()
        payment.status = Payment.STATUS_REJECTED
        payment.verified_by = admin.id
        payment.verified_at = now
        payment.note = (note.strip() if note and note.strip() else payment.note)
        payment.updated_at = now
        self.db.flush()

        booking = payment.booking
        still_waiting = (
            self.db.scalar(
                select(Payment.id).where(
                    Payment.booking_id == booking.id,
                    Payment.status == Payment.STATUS_UNVERIFIED,
                )
            )
            is not None
        )

        if booking.status == Booking.STATUS_WAITING_VERIFICATION and not still_waiting:
            suffix = f": {note}" if note else "."
            self.transition_to(
                booking,
                Booking.STATUS_PENDING,
                f"Pembayaran ditolak admin{suffix}",
                admin.id,
            )

        self.db.commit()
        self.db.refresh(payment)
        return payment

    # ------------------------------------------------------------------
    # Helpers
    # ------------------------------------------------------------------
    def transition_to(
        self,
        booking: Booking,
        status: str,
        note: str | None = None,
        changed_by: int | None = None,
    ) -> None:
        previous = booking.status
        booking.status = status
        now = datetime.utcnow()

        if status == Booking.STATUS_CANCELLED and booking.cancelled_at is None:
            booking.cancelled_at = now
        if status == Booking.STATUS_COMPLETED and booking.completed_at is None:
            booking.completed_at = now
        booking.updated_at = now
        self.db.flush()

        if previous == status:
            return

        self.db.add(
            BookingStatusHistory(
                booking_id=booking.id,
                status=status,
                note=note,
                changed_by=changed_by,
                created_at=now,
                updated_at=now,
            )
        )
        self.db.flush()

    def generate_code(self) -> str:
        while True:
            suffix = "".join(random.choices(string.ascii_uppercase, k=4))
            code = f"MPW-{datetime.now():%y%m%d}-{suffix}"
            if self.db.scalar(select(Booking.id).where(Booking.code == code)) is None:
                return code

    def _can_be_cancelled(self, booking: Booking) -> bool:
        if booking.status == Booking.STATUS_PENDING:
            return True
        if booking.status != Booking.STATUS_WAITING_VERIFICATION:
            return False

        approved_dp = (
            self.db.scalar(
                select(Payment.id).where(
                    Payment.booking_id == booking.id,
                    Payment.type == Payment.TYPE_DP,
                    Payment.status == Payment.STATUS_APPROVED,
                )
            )
            is not None
        )
        return not approved_dp
