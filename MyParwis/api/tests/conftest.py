from __future__ import annotations

import os
import tempfile
from datetime import date, timedelta
from pathlib import Path

import pytest

TMP_DIR = Path(tempfile.mkdtemp(prefix="myparwis-api-test-"))
os.environ["DATABASE_URL"] = f"sqlite:///{TMP_DIR / 'test.db'}"
os.environ["STORAGE_ROOT"] = str(TMP_DIR / "storage")
os.environ["PUBLIC_BASE_URL"] = "http://testserver"
os.environ["MIDTRANS_SERVER_KEY"] = ""
os.environ["MIDTRANS_IS_PRODUCTION"] = "false"

from fastapi.testclient import TestClient  # noqa: E402

from app.database import Base, SessionLocal, engine  # noqa: E402
from app.main import app  # noqa: E402
from app.models import Bus, Destination, User  # noqa: E402
from app.security import hash_password  # noqa: E402

PNG_BYTES = (
    b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01"
    b"\x08\x06\x00\x00\x00\x1f\x15\xc4\x89\x00\x00\x00\nIDATx\x9cc\x00\x01"
    b"\x00\x00\x05\x00\x01\r\n-\xb4\x00\x00\x00\x00IEND\xaeB`\x82"
)


@pytest.fixture()
def client():
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)

    db = SessionLocal()
    db.add(
        User(
            name="Admin MyParwis",
            email="admin@example.com",
            phone="081200000000",
            role=User.ROLE_ADMIN,
            password=hash_password("password123"),
        )
    )
    db.add(
        Bus(
            name="Bus Nusantara",
            slug="bus-nusantara",
            plate_number="B 1234 XYZ",
            category=Bus.CATEGORY_BIG_BUS,
            capacity=45,
            facilities=["AC", "WiFi", "Toilet"],
            description="Armada nyaman untuk perjalanan jauh.",
            price_per_day=1_000_000,
            status=Bus.STATUS_ACTIVE,
            sort_order=1,
        )
    )
    db.add(
        Bus(
            name="Bus Maintenance",
            slug="bus-maintenance",
            category=Bus.CATEGORY_MEDIUM_BUS,
            capacity=30,
            price_per_day=800_000,
            status=Bus.STATUS_MAINTENANCE,
            sort_order=2,
        )
    )
    db.add(
        Destination(
            name="Bali",
            slug="bali",
            additional_price=500_000,
            is_active=True,
        )
    )
    db.add(
        Destination(
            name="Bandung",
            slug="bandung",
            additional_price=250_000,
            is_active=True,
        )
    )
    db.commit()
    db.close()

    with TestClient(app) as test_client:
        yield test_client


def register(client: TestClient, email: str = "user@example.com") -> dict:
    response = client.post(
        "/api/register",
        json={
            "name": "Pengguna Uji",
            "email": email,
            "phone": "081234567890",
            "password": "password123",
            "password_confirmation": "password123",
            "device_name": "pytest",
        },
    )
    assert response.status_code == 201, response.text
    return response.json()["data"]


def auth_headers(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


def admin_token(client: TestClient) -> str:
    response = client.post(
        "/api/login",
        json={
            "email": "admin@example.com",
            "password": "password123",
            "device_name": "pytest-admin",
        },
    )
    assert response.status_code == 200, response.text
    return response.json()["data"]["token"]


def tomorrow(days: int = 2) -> str:
    return (date.today() + timedelta(days=days)).isoformat()


def create_booking(client: TestClient, token: str, *, bus_id: int = 1) -> dict:
    response = client.post(
        "/api/bookings",
        headers=auth_headers(token),
        json={
            "bus_id": bus_id,
            "destination_id": 1,
            "start_date": tomorrow(3),
            "end_date": tomorrow(4),
            "pickup_point": "Jl. Merdeka No. 1",
            "notes": "Tolong datang lebih awal.",
        },
    )
    assert response.status_code == 201, response.text
    return response.json()["data"]
