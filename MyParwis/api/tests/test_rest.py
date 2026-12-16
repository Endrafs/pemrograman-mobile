from __future__ import annotations

from conftest import (
    PNG_BYTES,
    admin_token,
    auth_headers,
    create_booking,
    register,
    tomorrow,
)

from app import serializers
from app.config import settings


def test_media_urls_follow_request_host():
    original = settings.public_base_url
    object.__setattr__(settings, "public_base_url", "http://localhost:8000")
    token = serializers.set_request_base_url("http://192.168.1.50:8000")

    try:
        assert serializers.storage_url("bus-logos/logo.png") == (
            "http://192.168.1.50:8000/storage/bus-logos/logo.png"
        )
    finally:
        serializers.reset_request_base_url(token)
        object.__setattr__(settings, "public_base_url", original)


def test_health_settings_and_catalog(client):
    health = client.get("/api/health")
    assert health.status_code == 200
    assert health.json()["status"] == "ok"

    settings = client.get("/api/settings")
    assert settings.status_code == 200
    assert settings.json()["data"]["company_name"] == "MyParwis"

    buses = client.get("/api/buses")
    assert buses.status_code == 200
    assert [bus["name"] for bus in buses.json()["data"]] == ["Bus Nusantara"]
    bus = buses.json()["data"][0]
    assert bus["price_label"] == "Rp1.000.000"
    assert bus["facilities"] == ["AC", "WiFi", "Toilet"]

    filtered = client.get("/api/buses", params={"min_capacity": 51})
    assert filtered.json()["data"] == []

    detail = client.get("/api/buses/1")
    assert detail.status_code == 200
    assert detail.json()["data"]["slug"] == "bus-nusantara"

    destinations = client.get("/api/destinations")
    assert [item["name"] for item in destinations.json()["data"]] == ["Bali", "Bandung"]

    availability = client.get(
        "/api/buses/1/availability",
        params={"start_date": "2030-01-10", "end_date": "2030-01-12"},
    )
    assert availability.status_code == 200
    assert availability.json()["data"]["days"] == 3
    assert availability.json()["data"]["available"] is True


def test_auth_register_login_logout(client):
    data = register(client)
    token = data["token"]
    assert data["user"]["role"] == "customer"
    # Pertemuan 10: login mengembalikan JWT header.payload.signature.
    assert token.count(".") == 2
    assert data["access_token"] == token

    me = client.get("/api/me", headers=auth_headers(token))
    assert me.status_code == 200
    assert me.json()["data"]["email"] == "user@example.com"
    assert me.json()["data"]["is_active"] is True

    profile = client.get("/api/users/me", headers=auth_headers(token))
    assert profile.status_code == 200
    assert profile.json()["data"]["name"] == "Pengguna Uji"

    duplicate = client.post(
        "/api/register",
        json={
            "name": "Lain",
            "email": "user@example.com",
            "phone": "0812",
            "password": "password123",
            "password_confirmation": "password123",
        },
    )
    assert duplicate.status_code == 422
    assert duplicate.json()["errors"]["email"] == ["Email sudah terdaftar."]

    login = client.post(
        "/api/login",
        json={"email": "user@example.com", "password": "password123"},
    )
    assert login.status_code == 200
    new_token = login.json()["data"]["token"]
    assert new_token != token

    wrong = client.post(
        "/api/login",
        json={"email": "user@example.com", "password": "salah"},
    )
    assert wrong.status_code == 422
    assert wrong.json()["message"] == "Email atau password salah."

    # Login form OAuth2 dipakai tombol Authorize di Swagger UI.
    form = client.post(
        "/api/auth/login",
        data={"username": "user@example.com", "password": "password123"},
    )
    assert form.status_code == 200
    assert form.json()["token_type"] == "bearer"
    form_token = form.json()["access_token"]
    assert form_token.count(".") == 2
    assert (
        client.get("/api/users/me", headers=auth_headers(form_token)).status_code
        == 200
    )

    # Payload token yang diubah membuat tanda tangan tidak cocok -> 401.
    parts = token.split(".")
    parts[1] = ("A" if parts[1][0] != "A" else "B") + parts[1][1:]
    tampered = ".".join(parts)
    assert (
        client.get("/api/users/me", headers=auth_headers(tampered)).status_code
        == 401
    )

    # JWT bersifat stateless: logout tidak bisa mencabutnya dari server.
    # Klien menghapus token dari penyimpanan aman di perangkat.
    logout = client.post("/api/logout", headers=auth_headers(new_token))
    assert logout.status_code == 200
    assert client.get("/api/me", headers=auth_headers(new_token)).status_code == 200


def test_inactive_user_is_rejected(client):
    from sqlalchemy import select

    from app.database import SessionLocal
    from app.models import User

    data = register(client, "nonaktif@example.com")
    token = data["token"]

    db = SessionLocal()
    user = db.scalar(select(User).where(User.email == "nonaktif@example.com"))
    assert user is not None
    user.is_active = False
    db.commit()
    db.close()

    response = client.get("/api/users/me", headers=auth_headers(token))
    assert response.status_code == 403
    assert response.json()["message"] == "Akun dinonaktifkan oleh admin."


def test_google_login_creates_and_links_accounts(client, monkeypatch):
    from app.routers import auth as auth_router

    profiles = {
        "google-token-1": {
            "sub": "google-user-1",
            "email": "google@example.com",
            "email_verified": True,
            "name": "Google User",
            "picture": "https://example.com/avatar.png",
        },
        "google-token-2": {
            "sub": "google-user-2",
            "email": "linked@example.com",
            "email_verified": True,
            "name": "Akun Tertaut",
            "picture": "https://example.com/linked.png",
        },
    }

    async def fake_verify(id_token: str) -> dict:
        return profiles[id_token]

    monkeypatch.setattr(auth_router, "verify_google_id_token", fake_verify)

    first = client.post("/api/auth/google", json={"id_token": "google-token-1"})
    assert first.status_code == 200, first.text
    data = first.json()["data"]
    assert data["token"].count(".") == 2
    assert data["user"]["email"] == "google@example.com"
    assert data["user"]["avatar_url"] == "https://example.com/avatar.png"
    user_id = data["user"]["id"]

    me = client.get("/api/users/me", headers=auth_headers(data["token"]))
    assert me.status_code == 200
    assert me.json()["data"]["name"] == "Google User"

    # Login kedua dengan akun Google yang sama tidak membuat duplikat.
    second = client.post("/api/auth/google", json={"id_token": "google-token-1"})
    assert second.status_code == 200
    assert second.json()["data"]["user"]["id"] == user_id

    # Akun yang sudah terdaftar lewat email ditautkan ke Google, bukan
    # diduplikasi.
    registered = register(client, "linked@example.com")
    linked = client.post("/api/auth/google", json={"id_token": "google-token-2"})
    assert linked.status_code == 200, linked.text
    assert linked.json()["data"]["user"]["id"] == registered["user"]["id"]
    assert linked.json()["data"]["user"]["avatar_url"] == (
        "https://example.com/linked.png"
    )


def test_google_login_rejects_invalid_token(client, monkeypatch):
    from app.google_auth import GoogleAuthError
    from app.routers import auth as auth_router

    async def reject(_: str) -> dict:
        raise GoogleAuthError("Token Google tidak valid atau sudah kedaluwarsa.")

    monkeypatch.setattr(auth_router, "verify_google_id_token", reject)

    response = client.post("/api/auth/google", json={"id_token": "rusak"})
    assert response.status_code == 401
    assert response.json()["message"] == (
        "Token Google tidak valid atau sudah kedaluwarsa."
    )


def test_booking_payment_and_admin_approval(client):
    customer = register(client)
    token = customer["token"]

    booking = create_booking(client, token)
    assert booking["days"] == 2
    assert booking["total_price"] == 2_500_000
    assert booking["dp_amount"] == 1_250_000
    assert booking["status"] == "pending"
    assert booking["next_payment_type"] == "dp"
    assert booking["can_be_cancelled"] is True

    listed = client.get("/api/bookings", headers=auth_headers(token))
    assert listed.status_code == 200
    assert len(listed.json()["data"]) == 1

    unavailable = client.get(
        "/api/buses/1/availability",
        params={"start_date": booking["start_date"], "end_date": booking["end_date"]},
    )
    assert unavailable.json()["data"]["available"] is False

    upload = client.post(
        f"/api/bookings/{booking['code']}/payments",
        headers=auth_headers(token),
        data={"type": "dp", "note": "Transfer dari BCA"},
        files={"proof": ("proof.png", b"\x89PNG\r\n\x1a\n" + b"0" * 64, "image/png")},
    )
    assert upload.status_code == 201, upload.text
    payload = upload.json()["data"]
    assert payload["payment"]["status"] == "unverified"
    assert payload["booking"]["status"] == "waiting_verification"
    assert payload["payment"]["proof_url"].startswith("http://testserver/storage/")

    token_admin = admin_token(client)
    payments = client.get("/api/admin/payments", headers=auth_headers(token_admin))
    assert payments.status_code == 200
    payment_id = payments.json()["data"][0]["id"]

    approved = client.post(
        f"/api/admin/payments/{payment_id}/approve",
        headers=auth_headers(token_admin),
    )
    assert approved.status_code == 200
    assert approved.json()["data"]["status"] == "approved"

    detail = client.get(
        f"/api/bookings/{booking['code']}", headers=auth_headers(token)
    )
    assert detail.json()["data"]["status"] == "confirmed"
    assert detail.json()["data"]["paid_amount"] == 1_250_000
    assert detail.json()["data"]["next_payment_type"] == "settlement"

    dashboard = client.get("/api/admin/dashboard", headers=auth_headers(token_admin))
    assert dashboard.status_code == 200
    assert dashboard.json()["data"]["stats"]["revenue"] == 1_250_000
    assert len(dashboard.json()["data"]["recent_bookings"]) == 1


def test_midtrans_simulation_flow(client):
    customer = register(client, "midtrans@example.com")
    token = customer["token"]
    booking = create_booking(client, token)

    snap = client.post(
        f"/api/bookings/{booking['code']}/payments/snap",
        headers=auth_headers(token),
        json={"type": "dp"},
    )
    assert snap.status_code == 201, snap.text
    data = snap.json()["data"]
    assert data["mode"] == "simulation"
    assert data["configured"] is False
    assert data["reused"] is False
    assert data["snap_token"].startswith("SIMULATION-")
    assert [method["id"] for method in data["simulation"]["methods"]] == [
        "qris",
        "bca_va",
        "gopay",
    ]
    assert data["simulation"]["methods"][1]["va_number"].startswith("3901")
    assert data["simulation"]["gross_amount"] == 1_250_000

    simulate = client.post(
        f"/api/bookings/{booking['code']}/payments/{data['payment']['id']}/simulate",
        headers=auth_headers(token),
        json={"method": "qris"},
    )
    assert simulate.status_code == 200, simulate.text
    assert simulate.json()["data"]["payment"]["status"] == "approved"
    assert simulate.json()["data"]["booking"]["status"] == "confirmed"

    detail = client.get(f"/api/bookings/{booking['code']}", headers=auth_headers(token))
    assert detail.json()["data"]["is_fully_paid"] is False
    assert detail.json()["data"]["next_payment_type"] == "settlement"


def test_admin_bus_photo_and_settings(client):
    token = admin_token(client)

    created = client.post(
        "/api/admin/buses",
        headers=auth_headers(token),
        json={
            "name": "Bus Baru",
            "plate_number": "D 9999 AB",
            "category": "big_bus",
            "capacity": 50,
            "unit_count": 2,
            "facilities": ["AC", "  ", "TV"],
            "description": "Unit big bus",
            "address": "Jl. Uji No. 1",
            "whatsapp": "081200000001",
            "instagram": "@busbaru",
            "email": "busbaru@gmail.com",
            "facebook": "Bus Baru",
            "official_link": "https://busbaru.example.com",
            "video_url": "https://youtube.com/watch?v=abc",
            "terms": "Harga belum termasuk tol.",
            "payment_terms": "DP 50% saat booking.",
            "price_per_day": 2_000_000,
            "status": "active",
            "sort_order": 3,
        },
    )
    assert created.status_code == 201, created.text
    bus = created.json()["data"]
    assert bus["slug"] == "bus-baru"
    assert bus["facilities"] == ["AC", "TV"]
    assert bus["seat_count"] == 50
    assert bus["unit_count"] == 2
    assert bus["email"] == "busbaru@gmail.com"
    assert bus["video_url"] == "https://youtube.com/watch?v=abc"
    assert bus["payment_terms"] == "DP 50% saat booking."

    updated = client.put(
        f"/api/admin/buses/{bus['id']}",
        headers=auth_headers(token),
        json={
            "name": "Bus Baru",
            "plate_number": "D 9999 AB",
            "category": "big_bus",
            "capacity": 59,
            "unit_count": 2,
            "facilities": ["AC", "TV"],
            "description": "Unit big bus",
            "price_per_day": 2_100_000,
            "status": "maintenance",
            "sort_order": 3,
        },
    )
    assert updated.status_code == 200
    assert updated.json()["data"]["capacity"] == 59
    assert updated.json()["data"]["seat_count"] == 59
    assert updated.json()["data"]["status"] == "maintenance"

    photo = client.post(
        f"/api/admin/buses/{bus['id']}/photos",
        headers=auth_headers(token),
        data={"is_primary": "true"},
        files={"photo": ("bus.png", b"\x89PNG\r\n\x1a\n" + b"0" * 64, "image/png")},
    )
    assert photo.status_code == 201, photo.text
    photos = photo.json()["data"]["photos"]
    assert len(photos) == 1
    assert photos[0]["is_primary"] is True

    primary = client.post(
        f"/api/admin/buses/{bus['id']}/photos/{photos[0]['id']}/primary",
        headers=auth_headers(token),
    )
    assert primary.status_code == 200
    assert primary.json()["data"]["photos"][0]["is_primary"] is True

    removed = client.delete(
        f"/api/admin/buses/{bus['id']}/photos/{photos[0]['id']}",
        headers=auth_headers(token),
    )
    assert removed.status_code == 200
    assert removed.json()["data"]["photos"] == []

    video = client.post(
        f"/api/admin/buses/{bus['id']}/video",
        headers=auth_headers(token),
        files={
            "video": (
                "bus.mp4",
                b"\x00\x00\x00\x18ftypmp42" + b"0" * 64,
                "video/mp4",
            )
        },
    )
    assert video.status_code == 201, video.text
    assert video.json()["data"]["video_path_url"]

    video_removed = client.delete(
        f"/api/admin/buses/{bus['id']}/video", headers=auth_headers(token)
    )
    assert video_removed.status_code == 200
    assert video_removed.json()["data"]["video_path_url"] is None

    logo = client.post(
        f"/api/admin/buses/{bus['id']}/logo",
        headers=auth_headers(token),
        files={"logo": ("logo.png", b"\x89PNG\r\n\x1a\n" + b"0" * 64, "image/png")},
    )
    assert logo.status_code == 201, logo.text
    assert logo.json()["data"]["logo_path"].startswith("bus-logos/")
    assert logo.json()["data"]["logo_url"]

    logo_removed = client.delete(
        f"/api/admin/buses/{bus['id']}/logo", headers=auth_headers(token)
    )
    assert logo_removed.status_code == 200
    assert logo_removed.json()["data"]["logo_path"] is None
    assert logo_removed.json()["data"]["logo_url"] is None

    settings = client.put(
        "/api/admin/settings",
        headers=auth_headers(token),
        json={
            "company_name": "MyParwis Baru",
            "tagline": "Tagline baru",
            "description": "Deskripsi",
            "whatsapp": "0812",
            "instagram": "myparwis",
            "address": "Jakarta",
            "accent_color": "#0EA5E9",
            "dp_percentage": 40,
            "bank_name": "BCA",
            "bank_account_number": "123",
            "bank_account_name": "MyParwis",
        },
    )
    assert settings.status_code == 200, settings.text
    assert settings.json()["data"]["accent_color"] == "#0EA5E9"
    assert settings.json()["data"]["dp_percentage"] == 40

    public = client.get("/api/settings")
    assert public.json()["data"]["company_name"] == "MyParwis Baru"
    assert public.json()["data"]["accent_color"] == "#0EA5E9"

    deleted = client.delete(
        f"/api/admin/buses/{bus['id']}", headers=auth_headers(token)
    )
    assert deleted.status_code == 200
    assert client.get(f"/api/buses/{bus['id']}").status_code == 404


def test_admin_permissions(client):
    customer = register(client, "bukanadmin@example.com")
    response = client.get(
        "/api/admin/dashboard", headers=auth_headers(customer["token"])
    )
    assert response.status_code == 403

    anonymous = client.get("/api/admin/dashboard")
    assert anonymous.status_code == 401


def test_unit_count_limits_parallel_bookings(client):
    token = admin_token(client)
    created = client.post(
        "/api/admin/buses",
        headers=auth_headers(token),
        json={
            "name": "Medium Unit",
            "category": "medium_bus",
            "capacity": 30,
            "unit_count": 2,
            "facilities": ["AC"],
            "price_per_day": 1_200_000,
            "status": "active",
            "sort_order": 10,
        },
    )
    assert created.status_code == 201, created.text
    bus_id = created.json()["data"]["id"]
    assert created.json()["data"]["seat_count"] == 30
    assert created.json()["data"]["unit_count"] == 2

    first = register(client, "unit1@example.com")
    second = register(client, "unit2@example.com")
    create_booking(client, first["token"], bus_id=bus_id)
    create_booking(client, second["token"], bus_id=bus_id)

    third = register(client, "unit3@example.com")
    blocked = client.post(
        "/api/bookings",
        headers=auth_headers(third["token"]),
        json={
            "bus_id": bus_id,
            "destination_id": 1,
            "start_date": tomorrow(3),
            "end_date": tomorrow(4),
            "pickup_point": "Jl. Merdeka No. 1",
        },
    )
    assert blocked.status_code == 422, blocked.text

    availability = client.get(
        f"/api/buses/{bus_id}/availability",
        params={"start_date": tomorrow(3), "end_date": tomorrow(4)},
    )
    data = availability.json()["data"]
    assert data["unit_count"] == 2
    assert data["booked_units"] == 2
    assert data["available_units"] == 0
    assert data["available"] is False


def test_admin_rejects_seat_option_outside_category(client):
    token = admin_token(client)
    response = client.post(
        "/api/admin/buses",
        headers=auth_headers(token),
        json={
            "name": "Seat Salah",
            "category": "medium_bus",
            "capacity": 50,
            "price_per_day": 1_000_000,
            "status": "active",
        },
    )
    assert response.status_code == 422, response.text


def test_user_can_upload_and_delete_avatar(client):
    data = register(client, "avatar@example.com")
    token = data["token"]
    headers = auth_headers(token)

    uploaded = client.post(
        "/api/users/me/avatar",
        headers=headers,
        files={"avatar": ("profil.png", PNG_BYTES, "image/png")},
    )
    assert uploaded.status_code == 200, uploaded.text
    avatar_url = uploaded.json()["data"]["avatar_url"]
    assert "/storage/avatars/" in avatar_url
    assert avatar_url.endswith(".png")

    # Profil yang sama memuat URL foto terbaru.
    me = client.get("/api/users/me", headers=headers)
    assert me.json()["data"]["avatar_url"] == avatar_url

    invalid = client.post(
        "/api/users/me/avatar",
        headers=headers,
        files={"avatar": ("bukan-gambar.txt", b"nope", "text/plain")},
    )
    assert invalid.status_code == 422

    deleted = client.delete("/api/users/me/avatar", headers=headers)
    assert deleted.status_code == 200
    assert deleted.json()["data"]["avatar_url"] is None
