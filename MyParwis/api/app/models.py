from __future__ import annotations

from datetime import date, datetime
from decimal import Decimal

from sqlalchemy import (
    JSON,
    Boolean,
    Date,
    DateTime,
    ForeignKey,
    Integer,
    Numeric,
    String,
    Text,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .database import Base


def utcnow() -> datetime:
    return datetime.utcnow()


class User(Base):
    __tablename__ = "users"

    ROLE_CUSTOMER = "customer"
    ROLE_ADMIN = "admin"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    name: Mapped[str] = mapped_column(String(255))
    email: Mapped[str] = mapped_column(String(255), unique=True)
    phone: Mapped[str | None] = mapped_column(String(30), nullable=True)
    role: Mapped[str] = mapped_column(String(255), default=ROLE_CUSTOMER)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    avatar_path: Mapped[str | None] = mapped_column(String(255), nullable=True)
    google_id: Mapped[str | None] = mapped_column(
        String(64), nullable=True, unique=True
    )
    email_verified_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    password: Mapped[str] = mapped_column(String(255))
    remember_token: Mapped[str | None] = mapped_column(String(100), nullable=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow, onupdate=utcnow)

    bookings: Mapped[list["Booking"]] = relationship(back_populates="user")

    @property
    def is_admin(self) -> bool:
        return self.role == self.ROLE_ADMIN


class Bus(Base):
    __tablename__ = "buses"

    STATUS_ACTIVE = "active"
    STATUS_MAINTENANCE = "maintenance"
    STATUS_INACTIVE = "inactive"

    CATEGORY_BIG_BUS = "big_bus"
    CATEGORY_MEDIUM_BUS = "medium_bus"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    name: Mapped[str] = mapped_column(String(255))
    slug: Mapped[str] = mapped_column(String(255), unique=True)
    plate_number: Mapped[str | None] = mapped_column(String(255), nullable=True)
    category: Mapped[str] = mapped_column(String(255), default=CATEGORY_BIG_BUS)
    capacity: Mapped[int] = mapped_column(Integer, default=0)
    unit_count: Mapped[int] = mapped_column(Integer, default=1)
    facilities: Mapped[list | None] = mapped_column(JSON, nullable=True)
    description: Mapped[str | None] = mapped_column(Text, nullable=True)
    address: Mapped[str | None] = mapped_column(Text, nullable=True)
    whatsapp: Mapped[str | None] = mapped_column(String(30), nullable=True)
    instagram: Mapped[str | None] = mapped_column(String(100), nullable=True)
    email: Mapped[str | None] = mapped_column(String(255), nullable=True)
    facebook: Mapped[str | None] = mapped_column(String(255), nullable=True)
    official_link: Mapped[str | None] = mapped_column(String(512), nullable=True)
    video_url: Mapped[str | None] = mapped_column(String(512), nullable=True)
    video_path: Mapped[str | None] = mapped_column(String(255), nullable=True)
    logo_path: Mapped[str | None] = mapped_column(String(255), nullable=True)
    terms: Mapped[str | None] = mapped_column(Text, nullable=True)
    payment_terms: Mapped[str | None] = mapped_column(Text, nullable=True)
    price_per_day: Mapped[Decimal] = mapped_column(Numeric(15, 2), default=0)
    status: Mapped[str] = mapped_column(String(255), default=STATUS_ACTIVE)
    sort_order: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow, onupdate=utcnow)

    photos: Mapped[list["BusPhoto"]] = relationship(
        back_populates="bus",
        order_by="BusPhoto.sort_order",
        cascade="all, delete-orphan",
    )
    bookings: Mapped[list["Booking"]] = relationship(back_populates="bus")

    @property
    def primary_photo(self) -> "BusPhoto | None":
        for photo in self.photos:
            if photo.is_primary:
                return photo
        return self.photos[0] if self.photos else None

    @staticmethod
    def category_labels() -> dict[str, str]:
        return {
            Bus.CATEGORY_BIG_BUS: "Big Bus",
            Bus.CATEGORY_MEDIUM_BUS: "Medium Bus",
        }

    @staticmethod
    def seat_options() -> dict[str, list[int]]:
        return {
            Bus.CATEGORY_BIG_BUS: [50, 59],
            Bus.CATEGORY_MEDIUM_BUS: [30],
        }

    @staticmethod
    def allowed_seats(category: str) -> list[int]:
        return Bus.seat_options().get(category, [])

    @staticmethod
    def status_labels() -> dict[str, str]:
        return {
            Bus.STATUS_ACTIVE: "Aktif",
            Bus.STATUS_MAINTENANCE: "Perawatan",
            Bus.STATUS_INACTIVE: "Nonaktif",
        }


class BusPhoto(Base):
    __tablename__ = "bus_photos"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    bus_id: Mapped[int] = mapped_column(ForeignKey("buses.id", ondelete="CASCADE"))
    path: Mapped[str] = mapped_column(String(255))
    is_primary: Mapped[bool] = mapped_column(Boolean, default=False)
    sort_order: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow, onupdate=utcnow)

    bus: Mapped[Bus] = relationship(back_populates="photos")


class Destination(Base):
    __tablename__ = "destinations"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    name: Mapped[str] = mapped_column(String(255))
    slug: Mapped[str] = mapped_column(String(255), unique=True)
    additional_price: Mapped[Decimal] = mapped_column(Numeric(15, 2), default=0)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow, onupdate=utcnow)

    bookings: Mapped[list["Booking"]] = relationship(back_populates="destination")


class Booking(Base):
    __tablename__ = "bookings"

    STATUS_PENDING = "pending"
    STATUS_WAITING_VERIFICATION = "waiting_verification"
    STATUS_CONFIRMED = "confirmed"
    STATUS_ON_TRIP = "on_trip"
    STATUS_COMPLETED = "completed"
    STATUS_CANCELLED = "cancelled"

    BLOCKING_STATUSES = [
        STATUS_PENDING,
        STATUS_WAITING_VERIFICATION,
        STATUS_CONFIRMED,
        STATUS_ON_TRIP,
    ]

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    code: Mapped[str] = mapped_column(String(255), unique=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    bus_id: Mapped[int] = mapped_column(ForeignKey("buses.id"))
    destination_id: Mapped[int | None] = mapped_column(
        ForeignKey("destinations.id", ondelete="SET NULL"), nullable=True
    )
    start_date: Mapped[date] = mapped_column(Date)
    end_date: Mapped[date] = mapped_column(Date)
    pickup_point: Mapped[str] = mapped_column(String(255))
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    days: Mapped[int] = mapped_column(Integer, default=1)
    unit_price: Mapped[Decimal] = mapped_column(Numeric(15, 2), default=0)
    destination_fee: Mapped[Decimal] = mapped_column(Numeric(15, 2), default=0)
    total_price: Mapped[Decimal] = mapped_column(Numeric(15, 2), default=0)
    dp_percentage: Mapped[int] = mapped_column(Integer, default=50)
    dp_amount: Mapped[Decimal] = mapped_column(Numeric(15, 2), default=0)
    remaining_amount: Mapped[Decimal] = mapped_column(Numeric(15, 2), default=0)
    status: Mapped[str] = mapped_column(String(255), default=STATUS_PENDING)
    cancelled_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    completed_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow, onupdate=utcnow)

    user: Mapped[User] = relationship(back_populates="bookings")
    bus: Mapped[Bus] = relationship(back_populates="bookings")
    destination: Mapped[Destination | None] = relationship(back_populates="bookings")
    payments: Mapped[list["Payment"]] = relationship(
        back_populates="booking",
        order_by="Payment.id.desc()",
        cascade="all, delete-orphan",
    )
    status_histories: Mapped[list["BookingStatusHistory"]] = relationship(
        back_populates="booking",
        order_by="BookingStatusHistory.id.desc()",
        cascade="all, delete-orphan",
    )

    @staticmethod
    def status_labels() -> dict[str, str]:
        return {
            Booking.STATUS_PENDING: "Pending",
            Booking.STATUS_WAITING_VERIFICATION: "Menunggu Verifikasi",
            Booking.STATUS_CONFIRMED: "Dikonfirmasi",
            Booking.STATUS_ON_TRIP: "Berjalan",
            Booking.STATUS_COMPLETED: "Selesai",
            Booking.STATUS_CANCELLED: "Dibatalkan",
        }


class Payment(Base):
    __tablename__ = "payments"

    TYPE_DP = "dp"
    TYPE_SETTLEMENT = "settlement"

    STATUS_UNVERIFIED = "unverified"
    STATUS_APPROVED = "approved"
    STATUS_REJECTED = "rejected"

    PROVIDER_MANUAL = "manual"
    PROVIDER_MIDTRANS = "midtrans"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    booking_id: Mapped[int] = mapped_column(ForeignKey("bookings.id", ondelete="CASCADE"))
    type: Mapped[str] = mapped_column(String(255), default=TYPE_DP)
    amount: Mapped[Decimal] = mapped_column(Numeric(15, 2), default=0)
    provider: Mapped[str] = mapped_column(String(255), default=PROVIDER_MANUAL)
    provider_order_id: Mapped[str | None] = mapped_column(String(255), unique=True, nullable=True)
    snap_token: Mapped[str | None] = mapped_column(String(255), nullable=True)
    snap_redirect_url: Mapped[str | None] = mapped_column(Text, nullable=True)
    proof_path: Mapped[str | None] = mapped_column(String(255), nullable=True)
    status: Mapped[str] = mapped_column(String(255), default=STATUS_UNVERIFIED)
    note: Mapped[str | None] = mapped_column(Text, nullable=True)
    verified_by: Mapped[int | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    verified_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    paid_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow, onupdate=utcnow)

    booking: Mapped[Booking] = relationship(back_populates="payments")
    verifier: Mapped[User | None] = relationship(foreign_keys=[verified_by])

    @property
    def is_midtrans(self) -> bool:
        return self.provider == self.PROVIDER_MIDTRANS

    @staticmethod
    def type_labels() -> dict[str, str]:
        return {Payment.TYPE_DP: "DP", Payment.TYPE_SETTLEMENT: "Pelunasan"}

    @staticmethod
    def status_labels() -> dict[str, str]:
        return {
            Payment.STATUS_UNVERIFIED: "Menunggu Verifikasi",
            Payment.STATUS_APPROVED: "Disetujui",
            Payment.STATUS_REJECTED: "Ditolak",
        }


class BookingStatusHistory(Base):
    __tablename__ = "booking_status_histories"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    booking_id: Mapped[int] = mapped_column(ForeignKey("bookings.id", ondelete="CASCADE"))
    status: Mapped[str] = mapped_column(String(255))
    note: Mapped[str | None] = mapped_column(Text, nullable=True)
    changed_by: Mapped[int | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    created_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow, onupdate=utcnow)

    booking: Mapped[Booking] = relationship(back_populates="status_histories")


class AppSetting(Base):
    __tablename__ = "app_settings"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    company_name: Mapped[str] = mapped_column(String(255), default="MyParwis")
    tagline: Mapped[str] = mapped_column(String(255), default="Sewa Bus Pariwisata Nyaman & Terpercaya")
    description: Mapped[str | None] = mapped_column(Text, nullable=True)
    logo_path: Mapped[str | None] = mapped_column(String(255), nullable=True)
    hero_path: Mapped[str | None] = mapped_column(String(255), nullable=True)
    whatsapp: Mapped[str | None] = mapped_column(String(255), nullable=True)
    instagram: Mapped[str | None] = mapped_column(String(255), nullable=True)
    address: Mapped[str | None] = mapped_column(String(255), nullable=True)
    accent_color: Mapped[str] = mapped_column(String(7), default="#7C3AED")
    dp_percentage: Mapped[int] = mapped_column(Integer, default=50)
    bank_name: Mapped[str | None] = mapped_column(String(255), nullable=True)
    bank_account_number: Mapped[str | None] = mapped_column(String(255), nullable=True)
    bank_account_name: Mapped[str | None] = mapped_column(String(255), nullable=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow, onupdate=utcnow)

    @staticmethod
    def defaults() -> dict:
        return {
            "company_name": "MyParwis",
            "tagline": "Sewa Bus Pariwisata Nyaman & Terpercaya",
            "description": (
                "MyParwis menyediakan armada bus pariwisata berkualitas dengan "
                "fasilitas modern. Booking mudah, harga transparan, dan pengalaman "
                "perjalanan yang tak terlupakan."
            ),
            "accent_color": "#7C3AED",
            "dp_percentage": 50,
            "whatsapp": "081234567890",
            "instagram": "myparwis",
            "address": "Indonesia",
            "bank_name": "Bank Mandiri",
            "bank_account_number": "1234567890",
            "bank_account_name": "MyParwis",
        }


class PersonalAccessToken(Base):
    __tablename__ = "personal_access_tokens"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    tokenable_type: Mapped[str] = mapped_column(String(255))
    tokenable_id: Mapped[int] = mapped_column(Integer)
    name: Mapped[str] = mapped_column(String(255))
    token: Mapped[str] = mapped_column(String(64), unique=True)
    abilities: Mapped[str | None] = mapped_column(Text, nullable=True)
    last_used_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    expires_at: Mapped[datetime | None] = mapped_column(DateTime, nullable=True)
    created_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime, default=utcnow, onupdate=utcnow)
