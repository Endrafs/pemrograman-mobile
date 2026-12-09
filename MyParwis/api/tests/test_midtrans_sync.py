from __future__ import annotations

import types

from app.services import midtrans as midtrans_module
from conftest import auth_headers, create_booking, register


class FakeResponse:
    def __init__(self, status_code: int, body: dict) -> None:
        self.status_code = status_code
        self._body = body

    def json(self) -> dict:
        return self._body


def test_midtrans_status_sync_marks_payment_paid(client, monkeypatch):
    fake_settings = types.SimpleNamespace(
        midtrans_configured=True,
        midtrans_server_key="SB-Mid-server-test",
        midtrans_client_key="SB-Mid-client-test",
        midtrans_is_production=False,
        midtrans_mode="sandbox",
        midtrans_snap_url="https://app.sandbox.midtrans.com/snap/v1/transactions",
        midtrans_api_base_url="https://api.sandbox.midtrans.com",
        public_base_url="http://testserver",
    )
    monkeypatch.setattr(midtrans_module, "settings", fake_settings)
    monkeypatch.setattr(
        midtrans_module.httpx,
        "post",
        lambda *args, **kwargs: FakeResponse(
            201,
            {
                "token": "snap-sync-token",
                "redirect_url": (
                    "https://app.sandbox.midtrans.com/snap/v2/vtweb/"
                    "snap-sync-token"
                ),
            },
        ),
    )

    customer = register(client, "midtrans-sync@example.com")
    booking = create_booking(client, customer["token"])

    snap = client.post(
        f"/api/bookings/{booking['code']}/payments/snap",
        headers=auth_headers(customer["token"]),
        json={"type": "dp"},
    )
    assert snap.status_code == 201, snap.text
    data = snap.json()["data"]
    assert data["configured"] is True
    assert data["mode"] == "sandbox"
    assert data["snap_token"] == "snap-sync-token"

    payment = data["payment"]
    assert payment["status"] == "unverified"

    monkeypatch.setattr(
        midtrans_module.httpx,
        "get",
        lambda *args, **kwargs: FakeResponse(
            200,
            {
                "status_code": "200",
                "order_id": payment["provider_order_id"],
                "transaction_status": "settlement",
                "fraud_status": "accept",
                "gross_amount": f"{payment['amount']:.2f}",
            },
        ),
    )

    synced = client.post(
        f"/api/bookings/{booking['code']}/payments/{payment['id']}/sync",
        headers=auth_headers(customer["token"]),
    )
    assert synced.status_code == 200, synced.text
    payload = synced.json()["data"]
    assert payload["payment"]["status"] == "approved"
    assert payload["payment"]["paid_at"] is not None
    assert payload["booking"]["status"] == "confirmed"
    assert payload["booking"]["paid_amount"] == 1_250_000


def test_status_sync_requires_midtrans_configuration(client):
    customer = register(client, "midtrans-sync-disabled@example.com")
    booking = create_booking(client, customer["token"])

    snap = client.post(
        f"/api/bookings/{booking['code']}/payments/snap",
        headers=auth_headers(customer["token"]),
        json={"type": "dp"},
    )
    assert snap.status_code == 201, snap.text
    payment_id = snap.json()["data"]["payment"]["id"]

    response = client.post(
        f"/api/bookings/{booking['code']}/payments/{payment_id}/sync",
        headers=auth_headers(customer["token"]),
    )
    assert response.status_code == 422
    assert "Sinkronisasi" in response.json()["message"]
