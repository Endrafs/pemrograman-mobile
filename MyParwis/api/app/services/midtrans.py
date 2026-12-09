from __future__ import annotations

import hmac
import zlib
from datetime import datetime, timedelta
from hashlib import sha512

import httpx
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..config import settings
from ..errors import ApiError
from ..models import AppSetting, Booking, Payment
from .bookings import BookingService


class MidtransService:
    def __init__(self, db: Session) -> None:
        self.db = db

    @property
    def is_configured(self) -> bool:
        return settings.midtrans_configured

    @property
    def mode(self) -> str:
        return settings.midtrans_mode

    def create_snap_transaction(
        self, booking: Booking, payment_type: str, amount: float
    ) -> dict[str, str]:
        if not self.is_configured:
            raise ApiError(
                422,
                "Server key Midtrans belum diisi di backend/.env.",
                {"payment": ["Server key Midtrans belum diisi di backend/.env."]},
            )

        order_id = self.make_order_id(booking, payment_type)
        label = "DP" if payment_type == Payment.TYPE_DP else "Pelunasan"

        payload = {
            "transaction_details": {
                "order_id": order_id,
                "gross_amount": int(round(amount)),
            },
            "item_details": [
                {
                    "id": f"{booking.code}-{payment_type}",
                    "price": int(round(amount)),
                    "quantity": 1,
                    "name": f"{label} {booking.code}"[:50],
                }
            ],
            "customer_details": {
                "first_name": (booking.user.name if booking.user else "Pelanggan")[:50],
                "email": booking.user.email if booking.user else None,
                "phone": booking.user.phone if booking.user else None,
            },
            "enabled_payments": [
                "credit_card",
                "bca_va",
                "bni_va",
                "bri_va",
                "permata_va",
                "other_va",
                "gopay",
                "shopeepay",
                "qris",
            ],
            "callbacks": {
                "finish": f"{settings.public_base_url}/payment/finish",
            },
        }

        try:
            response = httpx.post(
                settings.midtrans_snap_url,
                json=payload,
                auth=(settings.midtrans_server_key, ""),
                headers={"Accept": "application/json"},
                timeout=25,
            )
        except httpx.HTTPError as exception:
            raise ApiError(
                422,
                f"Gagal menghubungi Midtrans: {exception}",
                {"payment": ["Gagal menghubungi Midtrans."]},
            ) from exception

        if response.status_code >= 400:
            body = {}
            try:
                body = response.json()
            except ValueError:
                pass
            message = (
                (body.get("error_messages") or [None])[0]
                or body.get("status_message")
                or "Midtrans menolak permintaan pembayaran."
            )
            raise ApiError(
                422,
                f"Gagal membuat pembayaran Midtrans: {message}",
                {"payment": [f"Gagal membuat pembayaran Midtrans: {message}"]},
            )

        body = response.json()
        if not body.get("token") or not body.get("redirect_url"):
            raise ApiError(
                422,
                "Midtrans tidak mengembalikan token pembayaran.",
                {"payment": ["Midtrans tidak mengembalikan token pembayaran."]},
            )

        return {
            "order_id": order_id,
            "token": str(body["token"]),
            "redirect_url": str(body["redirect_url"]),
        }

    def simulated_snap(self, booking: Booking, payment_type: str) -> dict[str, str]:
        order_id = (
            f"{booking.code}-{payment_type}-SIM-{datetime.now():%Y%m%d%H%M%S}".upper()
        )
        return {
            "order_id": order_id,
            "token": f"SIMULATION-{order_id}",
            "redirect_url": "",
        }

    def simulation_payload(
        self,
        booking: Booking,
        payment: Payment,
        app_settings: AppSetting,
    ) -> dict:
        order_id = str(payment.provider_order_id or "")
        amount = float(payment.amount or 0)
        created_at = payment.created_at or datetime.utcnow()
        digits = "".join(character for character in order_id if character.isdigit()) or "1234"
        suffix = digits[-4:]
        va_number = "3901" + str(booking.id).zfill(8) + suffix

        return {
            "merchant_name": app_settings.company_name,
            "order_id": order_id,
            "gross_amount": amount,
            "gross_amount_label": "Rp" + f"{round(amount):,}".replace(",", "."),
            "expires_at": (created_at + timedelta(days=1)).isoformat(),
            "methods": [
                {
                    "id": "qris",
                    "label": "QRIS",
                    "description": (
                        "Scan QRIS dengan GoPay, OVO, DANA, ShopeePay, atau m-banking."
                    ),
                    "badge": "Instan",
                    "qr_string": self.fake_qris_payload(f"QRIS-{order_id}"),
                },
                {
                    "id": "bca_va",
                    "label": "BCA Virtual Account",
                    "description": "Transfer tepat sesuai nominal ke nomor Virtual Account.",
                    "badge": "Transfer bank",
                    "bank": "BCA",
                    "va_number": va_number,
                },
                {
                    "id": "gopay",
                    "label": "GoPay",
                    "description": "Bayar dengan saldo GoPay melalui aplikasi Gojek.",
                    "badge": "E-wallet",
                    "qr_string": self.fake_qris_payload(f"GOPAY-{order_id}"),
                },
            ],
        }

    def handle_notification(self, payload: dict) -> Payment:
        order_id = str(payload.get("order_id") or "")
        status_code = str(payload.get("status_code") or "")
        gross_amount = str(payload.get("gross_amount") or "")
        signature = str(payload.get("signature_key") or "")

        if not order_id or not signature:
            message = "Notifikasi Midtrans tidak lengkap."
            raise ApiError(422, message, {"order_id": [message]})

        expected = sha512(
            f"{order_id}{status_code}{gross_amount}{settings.midtrans_server_key}".encode()
        ).hexdigest()

        if not hmac.compare_digest(expected, signature):
            message = "Signature notifikasi Midtrans tidak valid."
            raise ApiError(422, message, {"signature_key": [message]})

        payment = self.db.scalar(
            select(Payment).where(
                Payment.provider == Payment.PROVIDER_MIDTRANS,
                Payment.provider_order_id == order_id,
            )
        )

        if payment is None:
            message = "Transaksi Midtrans tidak ditemukan."
            raise ApiError(422, message, {"order_id": [message]})

        transaction_status = str(payload.get("transaction_status") or "")
        fraud_status = str(payload.get("fraud_status") or "")
        paid = transaction_status == "settlement" or (
            transaction_status == "capture" and fraud_status == "accept"
        )

        if paid:
            return self.mark_paid(payment, order_id)

        if transaction_status in {"deny", "cancel", "expire", "failure"}:
            if payment.status == Payment.STATUS_UNVERIFIED:
                payment.status = Payment.STATUS_REJECTED
                payment.note = f"Pembayaran Midtrans {transaction_status}."
                payment.updated_at = datetime.utcnow()
                self.db.commit()
                self.db.refresh(payment)

        return payment

    def fetch_transaction_status(self, order_id: str) -> dict:
        """Ambil status transaksi langsung dari API Midtrans.

        Dipakai saat pengguna kembali dari halaman Snap. Webhook tetap menjadi
        jalur utama, tetapi sinkronisasi ini membuat status tetap akurat ketika
        notifikasi tidak bisa menjangkau server lokal (mis. tanpa tunnel).
        """
        if not self.is_configured:
            raise ApiError(
                422,
                "Server key Midtrans belum diisi di backend/.env.",
                {"payment": ["Server key Midtrans belum diisi di backend/.env."]},
            )

        if not order_id:
            message = "Transaksi Midtrans tidak memiliki Order ID."
            raise ApiError(422, message, {"payment": [message]})

        try:
            response = httpx.get(
                f"{settings.midtrans_api_base_url}/v2/{order_id}/status",
                auth=(settings.midtrans_server_key, ""),
                headers={"Accept": "application/json"},
                timeout=25,
            )
        except httpx.HTTPError as exception:
            raise ApiError(
                422,
                f"Gagal menghubungi Midtrans: {exception}",
                {"payment": ["Gagal menghubungi Midtrans."]},
            ) from exception

        body: dict = {}
        try:
            body = response.json()
        except ValueError:
            pass

        status_code = str(body.get("status_code") or "")
        if response.status_code >= 400 or status_code.startswith(("4", "5")):
            errors = body.get("error_messages") or []
            message = (
                body.get("status_message")
                or (errors[0] if errors else None)
                or "Midtrans menolak permintaan status transaksi."
            )
            raise ApiError(
                422,
                f"Gagal memeriksa status Midtrans: {message}",
                {"payment": [f"Gagal memeriksa status Midtrans: {message}"]},
            )

        return body

    def sync_payment(self, payment: Payment) -> Payment:
        """Sinkronkan status pembayaran dari API Midtrans.

        Hanya transaksi Midtrans yang belum lunas yang perlu diperiksa.
        """
        if payment.status == Payment.STATUS_APPROVED:
            return payment

        if not payment.is_midtrans:
            raise ApiError(
                422,
                "Transaksi ini bukan pembayaran Midtrans.",
                {"payment": ["Transaksi ini bukan pembayaran Midtrans."]},
            )

        body = self.fetch_transaction_status(str(payment.provider_order_id or ""))
        transaction_status = str(body.get("transaction_status") or "").lower()
        fraud_status = str(body.get("fraud_status") or "").lower()

        paid = transaction_status == "settlement" or (
            transaction_status == "capture" and fraud_status == "accept"
        )
        if paid:
            return self.mark_paid(payment, f"SYNC {payment.provider_order_id}")

        if transaction_status in {"deny", "cancel", "expire", "failure"}:
            if payment.status == Payment.STATUS_UNVERIFIED:
                payment.status = Payment.STATUS_REJECTED
                payment.note = f"Pembayaran Midtrans {transaction_status}."
                payment.updated_at = datetime.utcnow()
                self.db.commit()
                self.db.refresh(payment)

        return payment

    def mark_paid(self, payment: Payment, reference: str | None = None) -> Payment:
        if payment.status == Payment.STATUS_APPROVED:
            return payment

        now = datetime.utcnow()
        payment.status = Payment.STATUS_APPROVED
        payment.paid_at = now
        payment.verified_at = now
        payment.note = "Pembayaran online Midtrans berhasil" + (
            f" ({reference})" if reference else ""
        ) + "."
        payment.updated_at = now
        self.db.flush()

        booking = payment.booking
        if booking is not None and booking.status not in {
            Booking.STATUS_COMPLETED,
            Booking.STATUS_CANCELLED,
        }:
            note = (
                "DP dibayar melalui Midtrans."
                if payment.type == Payment.TYPE_DP
                else "Pelunasan dibayar melalui Midtrans."
            )
            BookingService(self.db).transition_to(
                booking,
                Booking.STATUS_CONFIRMED,
                note,
                booking.user_id,
            )

        self.db.commit()
        self.db.refresh(payment)
        return payment

    @staticmethod
    def make_order_id(booking: Booking, payment_type: str) -> str:
        return (
            f"{booking.code}-{payment_type}-{datetime.now():%Y%m%d%H%M%S}-"
            f"{int(datetime.now().microsecond % 1000):03d}"
        ).upper()

    @staticmethod
    def fake_qris_payload(seed: str) -> str:
        merchant_id = str(abs(zlib.crc32(seed.encode("utf-8"))) % 100000000000000).zfill(15)
        payload = (
            "00020101021226670016ID.CO.QRIS.WWW0118"
            + merchant_id
            + "5204581253033605802ID5914MyParwis Demo6007Jakarta6304"
        )
        return payload + f"{MidtransService.crc16(payload):04X}"

    @staticmethod
    def crc16(data: str) -> int:
        crc = 0xFFFF
        for byte in data.encode("utf-8"):
            crc ^= byte << 8
            for _ in range(8):
                if crc & 0x8000:
                    crc = ((crc << 1) ^ 0x1021) & 0xFFFF
                else:
                    crc = (crc << 1) & 0xFFFF
        return crc
