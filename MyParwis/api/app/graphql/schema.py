from __future__ import annotations

from dataclasses import asdict
from datetime import date, datetime
from typing import Optional

import strawberry
from sqlalchemy import func, or_, select, text
from sqlalchemy.orm import Session, selectinload
from strawberry.scalars import JSON
from strawberry.types import Info

from graphql import GraphQLError
from ..models import Booking, Bus, Destination, Payment, User
from ..schemas import BusPayload, SettingsPayload
from ..security import create_jwt, hash_password, verify_password
from ..serializers import (
    app_setting_admin,
    app_setting_public,
    booking_dict,
    bus_dict,
    destination_dict,
    payment_dict,
    user_dict,
)
from ..services.bookings import BookingService, load_booking, load_bookings
from ..services.midtrans import MidtransService
from ..services.settings import current_settings
from ..services.storage import delete_file


# ---------------------------------------------------------------------------
# GraphQL types
# ---------------------------------------------------------------------------
@strawberry.type
class UserType:
    id: int
    name: str
    email: str
    phone: Optional[str]
    role: str
    is_active: bool
    avatar_url: Optional[str]
    created_at: Optional[str]


@strawberry.type
class CustomerType:
    id: int
    name: str
    email: str
    phone: Optional[str]


@strawberry.type
class BusPhotoType:
    id: int
    url: Optional[str]
    is_primary: bool
    sort_order: int


@strawberry.type
class BusType:
    id: int
    name: str
    slug: str
    plate_number: Optional[str]
    category: str
    category_label: str
    capacity: int
    seat_count: int
    unit_count: int
    facilities: list[str]
    description: Optional[str]
    address: Optional[str]
    whatsapp: Optional[str]
    instagram: Optional[str]
    email: Optional[str]
    facebook: Optional[str]
    official_link: Optional[str]
    video_url: Optional[str]
    video_path: Optional[str]
    video_path_url: Optional[str]
    logo_path: Optional[str]
    logo_url: Optional[str]
    terms: Optional[str]
    payment_terms: Optional[str]
    price_per_day: float
    price_label: str
    status: str
    status_label: str
    sort_order: int
    primary_photo_url: Optional[str]
    photos: list[BusPhotoType]


@strawberry.type
class DestinationType:
    id: int
    name: str
    additional_price: float
    slug: Optional[str] = None
    additional_price_label: Optional[str] = None


@strawberry.type
class BankType:
    name: Optional[str]
    account_number: Optional[str]
    account_name: Optional[str]


@strawberry.type
class AppSettingsType:
    company_name: str
    tagline: Optional[str]
    description: Optional[str]
    logo_url: Optional[str]
    hero_url: Optional[str]
    whatsapp: Optional[str]
    instagram: Optional[str]
    address: Optional[str]
    accent_color: str
    dp_percentage: int
    bank: BankType
    bank_name: Optional[str] = None
    bank_account_number: Optional[str] = None
    bank_account_name: Optional[str] = None
    logo_path: Optional[str] = None
    hero_path: Optional[str] = None


@strawberry.type
class PaymentBookingBusType:
    id: int
    name: str


@strawberry.type
class PaymentBookingType:
    id: int
    code: str
    status: str
    status_label: str
    total_price: float
    total_price_label: str
    customer: Optional[CustomerType]
    bus: Optional[PaymentBookingBusType]


@strawberry.type
class PaymentType:
    id: int
    type: str
    type_label: str
    amount: float
    amount_label: str
    provider: str
    provider_label: str
    is_midtrans: bool
    provider_order_id: Optional[str]
    snap_token: Optional[str]
    snap_redirect_url: Optional[str]
    proof_url: Optional[str]
    status: str
    status_label: str
    note: Optional[str]
    verified_at: Optional[str]
    paid_at: Optional[str]
    created_at: Optional[str]
    booking: Optional[PaymentBookingType] = None


@strawberry.type
class StatusHistoryType:
    status: str
    status_label: str
    note: Optional[str]
    created_at: Optional[str]


@strawberry.type
class BookingBusType:
    id: int
    name: str
    category_label: str
    capacity: int
    primary_photo_url: Optional[str]


@strawberry.type
class PaymentInstructionsType:
    bank: BankType
    dp_amount: float
    remaining_amount: float


@strawberry.type
class BookingType:
    id: int
    code: str
    status: str
    status_label: str
    start_date: Optional[str]
    end_date: Optional[str]
    days: int
    pickup_point: str
    notes: Optional[str]
    customer: Optional[CustomerType]
    bus: Optional[BookingBusType]
    destination: Optional[DestinationType]
    unit_price: float
    unit_price_label: str
    destination_fee: float
    destination_fee_label: str
    total_price: float
    total_price_label: str
    dp_percentage: int
    dp_amount: float
    dp_amount_label: str
    remaining_amount: float
    remaining_amount_label: str
    paid_amount: float
    paid_amount_label: str
    is_fully_paid: bool
    can_be_cancelled: bool
    next_payment_type: Optional[str]
    payments: list[PaymentType]
    status_histories: list[StatusHistoryType]
    payment_instructions: PaymentInstructionsType
    created_at: Optional[str]


@strawberry.type
class DashboardStatsType:
    total_bookings: int
    active_bookings: int
    pending_payments: int
    revenue: float
    total_buses: int
    active_buses: int
    maintenance_buses: int
    inactive_buses: int
    total_customers: int


@strawberry.type
class AdminDashboardType:
    stats: DashboardStatsType
    recent_bookings: list[BookingType]
    pending_payments: list[PaymentType]


@strawberry.type
class AuthPayloadType:
    message: str
    user: UserType
    token: str


@strawberry.type
class MessageResultType:
    message: str


@strawberry.type
class PaymentResultType:
    message: str
    payment: PaymentType
    booking: BookingType


@strawberry.type
class SnapResultType:
    message: str
    provider: str
    mode: str
    configured: bool
    reused: bool
    snap_token: Optional[str]
    redirect_url: Optional[str]
    simulation: Optional[JSON]
    payment: PaymentType
    booking: BookingType


@strawberry.type
class AvailabilityType:
    bus_id: int
    start_date: str
    end_date: str
    days: int
    available: bool


# ---------------------------------------------------------------------------
# Input types
# ---------------------------------------------------------------------------
@strawberry.input
class RegisterInput:
    name: str
    email: str
    phone: str
    password: str
    password_confirmation: str
    device_name: Optional[str] = None


@strawberry.input
class LoginInput:
    email: str
    password: str
    device_name: Optional[str] = None


@strawberry.input
class BookingInput:
    bus_id: int
    start_date: date
    end_date: date
    pickup_point: str
    destination_id: Optional[int] = None
    notes: Optional[str] = None


@strawberry.input
class BusInput:
    name: str
    category: str
    capacity: int
    price_per_day: float
    status: str
    plate_number: Optional[str] = None
    unit_count: Optional[int] = 1
    facilities: Optional[list[str]] = None
    description: Optional[str] = None
    address: Optional[str] = None
    whatsapp: Optional[str] = None
    instagram: Optional[str] = None
    email: Optional[str] = None
    facebook: Optional[str] = None
    official_link: Optional[str] = None
    video_url: Optional[str] = None
    terms: Optional[str] = None
    payment_terms: Optional[str] = None
    sort_order: Optional[int] = 0


@strawberry.input
class SettingsInput:
    company_name: str
    accent_color: str
    dp_percentage: int
    tagline: Optional[str] = None
    description: Optional[str] = None
    whatsapp: Optional[str] = None
    instagram: Optional[str] = None
    address: Optional[str] = None
    bank_name: Optional[str] = None
    bank_account_number: Optional[str] = None
    bank_account_name: Optional[str] = None


# ---------------------------------------------------------------------------
# Mapping helpers
# ---------------------------------------------------------------------------
def _user(user: User) -> UserType:
    return UserType(**user_dict(user))


def _customer(user: User | None) -> CustomerType | None:
    if user is None:
        return None
    return CustomerType(id=user.id, name=user.name, email=user.email, phone=user.phone)



def _bus(bus: Bus) -> BusType:
    data = bus_dict(bus)
    return BusType(
        **{key: value for key, value in data.items() if key != "photos"},
        photos=[BusPhotoType(**photo) for photo in data["photos"]],
    )


def _destination(destination: Destination) -> DestinationType:
    return DestinationType(**destination_dict(destination))


def _payment(payment: Payment, *, include_booking: bool = False) -> PaymentType:
    data = payment_dict(payment, include_booking=include_booking)
    booking_data = data.pop("booking", None)
    booking = None
    if booking_data is not None:
        customer = booking_data.get("customer")
        bus = booking_data.get("bus")
        booking = PaymentBookingType(
            id=booking_data["id"],
            code=booking_data["code"],
            status=booking_data["status"],
            status_label=booking_data["status_label"],
            total_price=booking_data["total_price"],
            total_price_label=booking_data["total_price_label"],
            customer=CustomerType(**customer) if customer else None,
            bus=PaymentBookingBusType(**bus) if bus else None,
        )
    return PaymentType(**data, booking=booking)


def _booking(booking: Booking, settings_row, *, include_customer: bool = False) -> BookingType:
    data = booking_dict(booking, settings_row, include_customer=include_customer)
    customer = data.pop("customer", None)
    bus_data = data.pop("bus", None)
    destination_data = data.pop("destination", None)
    payments = data.pop("payments", [])
    histories = data.pop("status_histories", [])
    instructions = data.pop("payment_instructions")

    return BookingType(
        **data,
        customer=CustomerType(**customer) if customer else None,
        bus=BookingBusType(**bus_data) if bus_data else None,
        destination=DestinationType(**destination_data) if destination_data else None,
        payments=[_payment_from_dict(payment) for payment in payments],
        status_histories=[StatusHistoryType(**history) for history in histories],
        payment_instructions=PaymentInstructionsType(
            bank=BankType(**instructions["bank"]),
            dp_amount=instructions["dp_amount"],
            remaining_amount=instructions["remaining_amount"],
        ),
    )


def _payment_from_dict(data: dict) -> PaymentType:
    return PaymentType(**data)


def _settings_type(settings_row, *, admin: bool = False) -> AppSettingsType:
    data = app_setting_admin(settings_row) if admin else app_setting_public(settings_row)
    bank = data.pop("bank")
    return AppSettingsType(**data, bank=BankType(**bank))


# ---------------------------------------------------------------------------
# Context helpers
# ---------------------------------------------------------------------------
def _db(info: Info) -> Session:
    return info.context["db"]


def _user_from_context(info: Info) -> User:
    user = info.context.get("user")
    if user is None:
        raise GraphQLError("Unauthenticated.")
    return user


def _admin_from_context(info: Info) -> User:
    user = _user_from_context(info)
    if not user.is_admin:
        raise GraphQLError("Akses hanya untuk admin.")
    return user


def _settings_row(db: Session):
    return current_settings(db)


def _payment_query():
    return select(Payment).options(
        selectinload(Payment.booking).selectinload(Booking.user),
        selectinload(Payment.booking).selectinload(Booking.bus),
        selectinload(Payment.verifier),
    )


def _bus_values(payload: BusPayload) -> dict:
    if payload.category not in Bus.category_labels():
        raise GraphQLError("Kategori PO Bus tidak valid.")
    if payload.status not in Bus.status_labels():
        raise GraphQLError("Status PO Bus tidak valid.")
    return {
        "name": payload.name.strip(),
        "plate_number": payload.plate_number.strip() if payload.plate_number else None,
        "category": payload.category,
        "capacity": payload.capacity,
        "unit_count": payload.unit_count or 1,
        "facilities": [
            str(item).strip() for item in (payload.facilities or []) if str(item).strip()
        ],
        "description": _optional(payload.description),
        "address": _optional(payload.address),
        "whatsapp": _optional(payload.whatsapp),
        "instagram": _optional(payload.instagram),
        "email": _optional(payload.email),
        "facebook": _optional(payload.facebook),
        "official_link": _optional(payload.official_link),
        "video_url": _optional(payload.video_url),
        "terms": _optional(payload.terms),
        "payment_terms": _optional(payload.payment_terms),
        "price_per_day": payload.price_per_day,
        "status": payload.status,
        "sort_order": payload.sort_order or 0,
    }


def _optional(value: str | None) -> str | None:
    if value is None:
        return None
    cleaned = value.strip()
    return cleaned or None


def _slugify(value: str) -> str:
    import re

    slug = re.sub(r"[^a-z0-9]+", "-", value.lower()).strip("-")
    return slug or "armada"


def _unique_slug(db: Session, name: str) -> str:
    base = _slugify(name)
    candidate = base
    counter = 2
    while db.scalar(select(Bus.id).where(Bus.slug == candidate)) is not None:
        candidate = f"{base}-{counter}"
        counter += 1
    return candidate


def _load_bus(db: Session, bus_id: int) -> Bus:
    bus = db.scalar(
        select(Bus)
        .options(selectinload(Bus.photos))
        .where(Bus.id == bus_id)
        .execution_options(populate_existing=True)
    )
    if bus is None:
        raise GraphQLError("PO Bus tidak ditemukan.")
    return bus


def _admin_booking(db: Session, code: str) -> Booking:
    row = db.scalar(select(Booking).where(Booking.code == code))
    if row is None:
        raise GraphQLError("Pesanan tidak ditemukan.")
    return load_booking(db, row.id)


# ---------------------------------------------------------------------------
# Queries
# ---------------------------------------------------------------------------
@strawberry.type
class Query:
    @strawberry.field
    def health(self, info: Info) -> str:
        try:
            _db(info).execute(text("SELECT 1"))
            return "ok"
        except Exception:  # noqa: BLE001
            return "error"

    @strawberry.field
    def settings(self, info: Info) -> AppSettingsType:
        db = _db(info)
        row = _settings_row(db)
        db.commit()
        return _settings_type(row)

    @strawberry.field
    def buses(
        self,
        info: Info,
        search: Optional[str] = None,
        category: Optional[str] = None,
    ) -> list[BusType]:
        db = _db(info)
        query = (
            select(Bus)
            .options(selectinload(Bus.photos))
            .where(Bus.status == Bus.STATUS_ACTIVE)
        )
        if search and search.strip():
            pattern = f"%{search.strip()}%"
            query = query.where(or_(Bus.name.ilike(pattern), Bus.plate_number.ilike(pattern)))
        if category:
            query = query.where(Bus.category == category)
        buses = db.scalars(query.order_by(Bus.sort_order, Bus.name)).all()
        return [_bus(bus) for bus in buses]

    @strawberry.field
    def bus(self, info: Info, id: int) -> Optional[BusType]:
        bus = _load_bus(_db(info), id)
        if bus.status != Bus.STATUS_ACTIVE:
            return None
        return _bus(bus)

    @strawberry.field
    def destinations(self, info: Info) -> list[DestinationType]:
        db = _db(info)
        rows = db.scalars(
            select(Destination)
            .where(Destination.is_active.is_(True))
            .order_by(Destination.name)
        ).all()
        return [_destination(row) for row in rows]

    @strawberry.field
    def me(self, info: Info) -> UserType:
        return _user(_user_from_context(info))

    @strawberry.field
    def bookings(self, info: Info, status: Optional[str] = None) -> list[BookingType]:
        db = _db(info)
        user = _user_from_context(info)
        query = select(Booking).where(Booking.user_id == user.id)
        if status:
            query = query.where(Booking.status == status)
        rows = load_bookings(db, query.order_by(Booking.created_at.desc(), Booking.id.desc()))
        settings_row = _settings_row(db)
        return [_booking(row, settings_row) for row in rows]

    @strawberry.field
    def booking(self, info: Info, code: str) -> BookingType:
        db = _db(info)
        user = _user_from_context(info)
        row = db.scalar(select(Booking).where(Booking.code == code))
        if row is None:
            raise GraphQLError("Pesanan tidak ditemukan.")
        if row.user_id != user.id:
            raise GraphQLError("Pesanan ini bukan milik Anda.")
        booking = load_booking(db, row.id)
        return _booking(booking, _settings_row(db))

    @strawberry.field
    def booking_availability(
        self, info: Info, bus_id: int, start_date: date, end_date: date
    ) -> AvailabilityType:
        db = _db(info)
        bus = db.get(Bus, bus_id)
        if bus is None or bus.status != Bus.STATUS_ACTIVE:
            raise GraphQLError("PO Bus tidak ditemukan.")
        if end_date < start_date:
            raise GraphQLError("Tanggal selesai tidak boleh sebelum tanggal mulai.")
        return AvailabilityType(
            bus_id=bus.id,
            start_date=start_date.isoformat(),
            end_date=end_date.isoformat(),
            days=(end_date - start_date).days + 1,
            available=BookingService(db).is_bus_available(bus, start_date, end_date),
        )

    @strawberry.field
    def admin_dashboard(self, info: Info) -> AdminDashboardType:
        _admin_from_context(info)
        db = _db(info)
        stats = DashboardStatsType(
            total_bookings=db.scalar(select(func.count()).select_from(Booking)) or 0,
            active_bookings=db.scalar(
                select(func.count())
                .select_from(Booking)
                .where(Booking.status.in_(Booking.BLOCKING_STATUSES))
            )
            or 0,
            pending_payments=db.scalar(
                select(func.count())
                .select_from(Payment)
                .where(Payment.status == Payment.STATUS_UNVERIFIED)
            )
            or 0,
            revenue=float(
                db.scalar(
                    select(func.coalesce(func.sum(Payment.amount), 0)).where(
                        Payment.status == Payment.STATUS_APPROVED
                    )
                )
                or 0
            ),
            total_buses=db.scalar(select(func.count()).select_from(Bus)) or 0,
            active_buses=db.scalar(
                select(func.count()).select_from(Bus).where(Bus.status == Bus.STATUS_ACTIVE)
            )
            or 0,
            maintenance_buses=db.scalar(
                select(func.count())
                .select_from(Bus)
                .where(Bus.status == Bus.STATUS_MAINTENANCE)
            )
            or 0,
            inactive_buses=db.scalar(
                select(func.count())
                .select_from(Bus)
                .where(Bus.status == Bus.STATUS_INACTIVE)
            )
            or 0,
            total_customers=db.scalar(
                select(func.count()).select_from(User).where(User.role == User.ROLE_CUSTOMER)
            )
            or 0,
        )

        settings_row = _settings_row(db)
        recent = load_bookings(
            db, select(Booking).order_by(Booking.created_at.desc(), Booking.id.desc()).limit(5)
        )
        pending = db.scalars(
            _payment_query()
            .where(Payment.status == Payment.STATUS_UNVERIFIED)
            .order_by(Payment.created_at.desc(), Payment.id.desc())
            .limit(5)
        ).all()

        return AdminDashboardType(
            stats=stats,
            recent_bookings=[
                _booking(row, settings_row, include_customer=True) for row in recent
            ],
            pending_payments=[_payment(row, include_booking=True) for row in pending],
        )

    @strawberry.field
    def admin_bookings(
        self, info: Info, status: Optional[str] = None, search: Optional[str] = None
    ) -> list[BookingType]:
        _admin_from_context(info)
        db = _db(info)
        query = select(Booking)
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
        rows = load_bookings(
            db, query.order_by(Booking.created_at.desc(), Booking.id.desc())
        )
        settings_row = _settings_row(db)
        return [_booking(row, settings_row, include_customer=True) for row in rows]

    @strawberry.field
    def admin_payments(
        self,
        info: Info,
        status: Optional[str] = None,
        type: Optional[str] = None,
        search: Optional[str] = None,
    ) -> list[PaymentType]:
        _admin_from_context(info)
        db = _db(info)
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
        rows = db.scalars(
            query.order_by(Payment.created_at.desc(), Payment.id.desc())
        ).all()
        return [_payment(row, include_booking=True) for row in rows]

    @strawberry.field
    def admin_buses(self, info: Info) -> list[BusType]:
        _admin_from_context(info)
        db = _db(info)
        rows = db.scalars(
            select(Bus).options(selectinload(Bus.photos)).order_by(Bus.sort_order, Bus.name)
        ).all()
        return [_bus(row) for row in rows]

    @strawberry.field
    def admin_settings(self, info: Info) -> AppSettingsType:
        _admin_from_context(info)
        db = _db(info)
        row = _settings_row(db)
        db.commit()
        return _settings_type(row, admin=True)


# ---------------------------------------------------------------------------
# Mutations
# ---------------------------------------------------------------------------
@strawberry.type
class Mutation:
    @strawberry.mutation
    def register(self, info: Info, input: RegisterInput) -> AuthPayloadType:
        db = _db(info)
        if input.password != input.password_confirmation:
            raise GraphQLError("Konfirmasi password tidak cocok.")
        if db.scalar(select(User.id).where(User.email == input.email.lower())) is not None:
            raise GraphQLError("Email sudah terdaftar.")

        user = User(
            name=input.name.strip(),
            email=input.email.strip().lower(),
            phone=input.phone.strip(),
            role=User.ROLE_CUSTOMER,
            password=hash_password(input.password),
        )
        db.add(user)
        db.flush()
        db.commit()
        db.refresh(user)
        token = create_jwt(user)
        return AuthPayloadType(
            message="Registrasi berhasil.", user=_user(user), token=token
        )

    @strawberry.mutation
    def login(self, info: Info, input: LoginInput) -> AuthPayloadType:
        db = _db(info)
        user = db.scalar(select(User).where(User.email == input.email.strip().lower()))
        if user is None or not verify_password(input.password, user.password):
            raise GraphQLError("Email atau password salah.")
        if not user.is_active:
            raise GraphQLError("Akun dinonaktifkan oleh admin.")
        token = create_jwt(user)
        db.commit()
        return AuthPayloadType(message="Login berhasil.", user=_user(user), token=token)

    @strawberry.mutation
    def logout(self, info: Info) -> MessageResultType:
        _user_from_context(info)
        return MessageResultType(message="Logout berhasil.")

    @strawberry.mutation
    def create_booking(self, info: Info, input: BookingInput) -> BookingType:
        db = _db(info)
        user = _user_from_context(info)
        booking = BookingService(db).create(
            user,
            {
                "bus_id": input.bus_id,
                "destination_id": input.destination_id,
                "start_date": input.start_date,
                "end_date": input.end_date,
                "pickup_point": input.pickup_point,
                "notes": input.notes,
            },
        )
        return _booking(booking, _settings_row(db))

    @strawberry.mutation
    def cancel_booking(self, info: Info, code: str) -> BookingType:
        db = _db(info)
        user = _user_from_context(info)
        row = db.scalar(select(Booking).where(Booking.code == code))
        if row is None:
            raise GraphQLError("Pesanan tidak ditemukan.")
        if row.user_id != user.id:
            raise GraphQLError("Pesanan ini bukan milik Anda.")
        booking = BookingService(db).cancel(load_booking(db, row.id), user.id)
        return _booking(booking, _settings_row(db))

    @strawberry.mutation
    def create_midtrans_payment(
        self, info: Info, code: str, type: str
    ) -> SnapResultType:
        db = _db(info)
        user = _user_from_context(info)
        row = db.scalar(select(Booking).where(Booking.code == code))
        if row is None:
            raise GraphQLError("Pesanan tidak ditemukan.")
        if row.user_id != user.id:
            raise GraphQLError("Pesanan ini bukan milik Anda.")
        booking = load_booking(db, row.id)

        if type not in {Payment.TYPE_DP, Payment.TYPE_SETTLEMENT}:
            raise GraphQLError("Jenis pembayaran tidak valid.")

        midtrans = MidtransService(db)
        pending = db.scalar(
            select(Payment)
            .where(
                Payment.booking_id == booking.id,
                Payment.type == type,
                Payment.status == Payment.STATUS_UNVERIFIED,
            )
            .order_by(Payment.id.desc())
        )
        if pending is not None and not pending.is_midtrans:
            raise GraphQLError("Bukti transfer sedang menunggu verifikasi admin.")
        if pending is not None and pending.snap_redirect_url:
            settings_row = _settings_row(db)
            return SnapResultType(
                message="Transaksi Midtrans berhasil dibuat.",
                provider=Payment.PROVIDER_MIDTRANS,
                mode=midtrans.mode,
                configured=midtrans.is_configured,
                reused=True,
                snap_token=pending.snap_token,
                redirect_url=pending.snap_redirect_url,
                simulation=None,
                payment=_payment(pending),
                booking=_booking(booking, settings_row),
            )

        BookingService(db).payment_amount(booking, type)
        if midtrans.is_configured:
            snap = midtrans.create_snap_transaction(
                booking,
                type,
                float(booking.dp_amount if type == Payment.TYPE_DP else booking.remaining_amount),
            )
        else:
            snap = midtrans.simulated_snap(booking, type)

        payment = BookingService(db).start_midtrans_payment(booking, type, snap, user.id)
        settings_row = _settings_row(db)
        booking = load_booking(db, booking.id)
        simulation = (
            None
            if midtrans.is_configured
            else midtrans.simulation_payload(booking, payment, settings_row)
        )
        return SnapResultType(
            message=(
                "Transaksi Midtrans berhasil dibuat."
                if midtrans.is_configured
                else "Mode simulasi Midtrans aktif. Isi MIDTRANS_SERVER_KEY untuk transaksi nyata."
            ),
            provider=Payment.PROVIDER_MIDTRANS,
            mode=midtrans.mode,
            configured=midtrans.is_configured,
            reused=False,
            snap_token=payment.snap_token,
            redirect_url=payment.snap_redirect_url,
            simulation=simulation,
            payment=_payment(payment),
            booking=_booking(booking, settings_row),
        )

    @strawberry.mutation
    def simulate_midtrans_payment(
        self, info: Info, code: str, payment_id: int, method: Optional[str] = None
    ) -> PaymentResultType:
        db = _db(info)
        user = _user_from_context(info)
        row = db.scalar(select(Booking).where(Booking.code == code))
        if row is None:
            raise GraphQLError("Pesanan tidak ditemukan.")
        if row.user_id != user.id:
            raise GraphQLError("Pesanan ini bukan milik Anda.")
        payment = db.get(Payment, payment_id)
        if payment is None or payment.booking_id != row.id:
            raise GraphQLError("Transaksi tidak ditemukan.")
        if not payment.is_midtrans:
            raise GraphQLError("Transaksi ini bukan pembayaran Midtrans.")

        midtrans = MidtransService(db)
        if midtrans.is_configured:
            raise GraphQLError("Simulasi tidak tersedia karena Midtrans sudah dikonfigurasi.")

        reference = "SIMULASI" if not method else f"SIMULASI {method.upper()}"
        payment = midtrans.mark_paid(payment, reference)
        booking = load_booking(db, row.id)
        return PaymentResultType(
            message="Simulasi pembayaran Midtrans berhasil.",
            payment=_payment(payment),
            booking=_booking(booking, _settings_row(db)),
        )

    # -- admin ---------------------------------------------------------
    @strawberry.mutation
    def admin_confirm_booking(self, info: Info, code: str) -> BookingType:
        admin = _admin_from_context(info)
        db = _db(info)
        booking = _admin_booking(db, code)
        if booking.status not in {Booking.STATUS_PENDING, Booking.STATUS_WAITING_VERIFICATION}:
            raise GraphQLError("Pesanan dengan status ini tidak dapat dikonfirmasi.")
        BookingService(db).transition_to(
            booking, Booking.STATUS_CONFIRMED, "Pesanan dikonfirmasi admin.", admin.id
        )
        db.commit()
        booking = load_booking(db, booking.id)
        return _booking(booking, _settings_row(db), include_customer=True)

    @strawberry.mutation
    def admin_start_trip(self, info: Info, code: str) -> BookingType:
        admin = _admin_from_context(info)
        db = _db(info)
        booking = _admin_booking(db, code)
        if booking.status != Booking.STATUS_CONFIRMED:
            raise GraphQLError("Hanya pesanan yang sudah dikonfirmasi yang dapat dimulai.")
        BookingService(db).transition_to(
            booking, Booking.STATUS_ON_TRIP, "Perjalanan dimulai.", admin.id
        )
        db.commit()
        booking = load_booking(db, booking.id)
        return _booking(booking, _settings_row(db), include_customer=True)

    @strawberry.mutation
    def admin_complete_booking(self, info: Info, code: str) -> BookingType:
        admin = _admin_from_context(info)
        db = _db(info)
        booking = _admin_booking(db, code)
        if booking.status != Booking.STATUS_ON_TRIP:
            raise GraphQLError("Hanya pesanan yang sedang berjalan yang dapat diselesaikan.")
        BookingService(db).transition_to(
            booking, Booking.STATUS_COMPLETED, "Perjalanan selesai.", admin.id
        )
        db.commit()
        booking = load_booking(db, booking.id)
        return _booking(booking, _settings_row(db), include_customer=True)

    @strawberry.mutation
    def admin_cancel_booking(
        self, info: Info, code: str, note: Optional[str] = None
    ) -> BookingType:
        admin = _admin_from_context(info)
        db = _db(info)
        booking = _admin_booking(db, code)
        service = BookingService(db)
        if not service._can_be_cancelled(booking):
            raise GraphQLError("Pesanan dengan status ini tidak dapat dibatalkan.")
        service.transition_to(
            booking,
            Booking.STATUS_CANCELLED,
            f"Dibatalkan admin: {note}" if note else "Pesanan dibatalkan admin.",
            admin.id,
        )
        db.commit()
        booking = load_booking(db, booking.id)
        return _booking(booking, _settings_row(db), include_customer=True)

    @strawberry.mutation
    def admin_approve_payment(self, info: Info, payment_id: int) -> PaymentType:
        admin = _admin_from_context(info)
        db = _db(info)
        payment = db.get(Payment, payment_id)
        if payment is None:
            raise GraphQLError("Pembayaran tidak ditemukan.")
        if payment.status != Payment.STATUS_UNVERIFIED:
            raise GraphQLError("Pembayaran ini sudah diproses.")
        payment = BookingService(db).approve_payment(payment, admin)
        payment = db.scalar(_payment_query().where(Payment.id == payment.id))
        return _payment(payment, include_booking=True)

    @strawberry.mutation
    def admin_reject_payment(
        self, info: Info, payment_id: int, note: str
    ) -> PaymentType:
        admin = _admin_from_context(info)
        db = _db(info)
        payment = db.get(Payment, payment_id)
        if payment is None:
            raise GraphQLError("Pembayaran tidak ditemukan.")
        if payment.status != Payment.STATUS_UNVERIFIED:
            raise GraphQLError("Pembayaran ini sudah diproses.")
        payment = BookingService(db).reject_payment(payment, admin, note)
        payment = db.scalar(_payment_query().where(Payment.id == payment.id))
        return _payment(payment, include_booking=True)

    @strawberry.mutation
    def admin_update_settings(
        self, info: Info, input: SettingsInput
    ) -> AppSettingsType:
        _admin_from_context(info)
        db = _db(info)
        payload = SettingsPayload(**asdict(input))
        row = _settings_row(db)
        for field, value in payload.model_dump().items():
            setattr(row, field, value)
        row.updated_at = datetime.utcnow()
        db.commit()
        db.refresh(row)
        return _settings_type(row, admin=True)

    @strawberry.mutation
    def admin_create_bus(self, info: Info, input: BusInput) -> BusType:
        _admin_from_context(info)
        db = _db(info)
        payload = BusPayload(**asdict(input))
        values = _bus_values(payload)
        bus = Bus(**values, slug=_unique_slug(db, values["name"]))
        db.add(bus)
        db.commit()
        return _bus(_load_bus(db, bus.id))

    @strawberry.mutation
    def admin_update_bus(self, info: Info, id: int, input: BusInput) -> BusType:
        _admin_from_context(info)
        db = _db(info)
        payload = BusPayload(**asdict(input))
        bus = _load_bus(db, id)
        for field, value in _bus_values(payload).items():
            setattr(bus, field, value)
        bus.updated_at = datetime.utcnow()
        db.commit()
        return _bus(_load_bus(db, bus.id))

    @strawberry.mutation
    def admin_delete_bus(self, info: Info, id: int) -> MessageResultType:
        _admin_from_context(info)
        db = _db(info)
        bus = _load_bus(db, id)
        if db.scalar(select(Booking.id).where(Booking.bus_id == bus.id).limit(1)) is not None:
            raise ApiError(
                422, "PO Bus memiliki riwayat pesanan. Ubah status menjadi nonaktif."
            )
        for photo in list(bus.photos):
            delete_file(photo.path)
        delete_file(bus.video_path)
        db.delete(bus)
        db.commit()
        return MessageResultType(message="PO Bus berhasil dihapus.")


schema = strawberry.Schema(query=Query, mutation=Mutation)
