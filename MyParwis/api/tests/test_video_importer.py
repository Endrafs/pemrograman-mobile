from __future__ import annotations

from conftest import admin_token, auth_headers

from app.config import settings
from app.services import video_importer

MP4_BYTES = b"\x00\x00\x00\x18ftypmp42\x00\x00\x00\x00"


def _bus_payload(**overrides):
    payload = {
        "name": "Bus Drive",
        "category": "big_bus",
        "capacity": 50,
        "price_per_day": 1_500_000,
        "status": "active",
    }
    payload.update(overrides)
    return payload


def test_direct_video_url_resolves_drive_and_direct_links():
    assert video_importer.direct_video_url(
        "https://drive.google.com/file/d/1naGqK5EiZ2pStXkpWqkzXupK09A0Xzl5/view?usp=sharing"
    ) == (
        "https://drive.usercontent.google.com/download?id="
        "1naGqK5EiZ2pStXkpWqkzXupK09A0Xzl5&export=download"
    )
    assert video_importer.direct_video_url(
        "https://drive.google.com/uc?id=1naGqK5EiZ2pStXkpWqkzXupK09A0Xzl5"
    ) == (
        "https://drive.usercontent.google.com/download?id="
        "1naGqK5EiZ2pStXkpWqkzXupK09A0Xzl5&export=download"
    )
    assert (
        video_importer.direct_video_url("https://cdn.example.com/bus/hero.mp4")
        == "https://cdn.example.com/bus/hero.mp4"
    )
    assert video_importer.direct_video_url("https://youtube.com/watch?v=abc") is None


def test_admin_create_bus_imports_drive_video(client, monkeypatch):
    requested: list[str] = []

    def fake_download(url: str) -> bytes:
        requested.append(url)
        return MP4_BYTES

    monkeypatch.setattr(video_importer, "_download", fake_download)

    response = client.post(
        "/api/admin/buses",
        headers=auth_headers(admin_token(client)),
        json=_bus_payload(
            video_url="https://drive.google.com/file/d/1abcXYZ_-/view?usp=sharing"
        ),
    )

    assert response.status_code == 201, response.text
    bus = response.json()["data"]
    assert requested == [
        "https://drive.usercontent.google.com/download?id=1abcXYZ_-&export=download"
    ]
    assert bus["video_url"].startswith("https://drive.google.com/")
    assert bus["video_path"].startswith("bus-videos/")
    assert bus["video_path"].endswith(".mp4")
    assert bus["video_path_url"].endswith(bus["video_path"])
    assert (settings.storage_root / bus["video_path"]).is_file()


def test_admin_update_bus_imports_new_drive_video(client, monkeypatch):
    monkeypatch.setattr(
        video_importer, "_download", lambda url: MP4_BYTES
    )
    token = admin_token(client)

    created = client.post(
        "/api/admin/buses",
        headers=auth_headers(token),
        json=_bus_payload(name="Bus Tanpa Video"),
    )
    assert created.status_code == 201, created.text
    bus_id = created.json()["data"]["id"]
    assert created.json()["data"]["video_path"] is None

    updated = client.put(
        f"/api/admin/buses/{bus_id}",
        headers=auth_headers(token),
        json=_bus_payload(
            name="Bus Tanpa Video",
            video_url="https://drive.google.com/file/d/1newvideoID/view",
        ),
    )

    assert updated.status_code == 200, updated.text
    bus = updated.json()["data"]
    assert bus["video_path"].startswith("bus-videos/")
    assert (settings.storage_root / bus["video_path"]).is_file()


def test_non_video_url_is_not_downloaded(client, monkeypatch):
    def fail(url: str) -> bytes:
        raise AssertionError("URL non-video tidak boleh diunduh")

    monkeypatch.setattr(video_importer, "_download", fail)

    response = client.post(
        "/api/admin/buses",
        headers=auth_headers(admin_token(client)),
        json=_bus_payload(
            name="Bus YouTube", video_url="https://youtube.com/watch?v=abc"
        ),
    )

    assert response.status_code == 201, response.text
    assert response.json()["data"]["video_path"] is None
