from __future__ import annotations

from uuid import uuid4
from urllib.parse import parse_qs, urlparse

import httpx

from ..config import settings
from ..models import Bus
from .storage import delete_file, storage_root

DRIVE_HOSTS = {
    "drive.google.com",
    "docs.google.com",
    "drive.usercontent.google.com",
}
DIRECT_VIDEO_EXTENSIONS = {"mp4", "webm"}
DRIVE_DOWNLOAD_URL = "https://drive.usercontent.google.com/download?id={id}&export=download"


def direct_video_url(raw: str | None) -> str | None:
    """Resolve a Google Drive share link or a direct MP4/WebM link.

    YouTube and other page links return ``None`` because they cannot be
    played inline by ``video_player``.
    """
    value = (raw or "").strip()
    if not value:
        return None

    parsed = urlparse(value)
    if parsed.scheme not in {"http", "https"} or not parsed.netloc:
        return None

    host = parsed.netloc.lower()
    if host in DRIVE_HOSTS:
        file_id = _drive_file_id(parsed)
        if file_id is None:
            return None
        return DRIVE_DOWNLOAD_URL.format(id=file_id)

    extension = parsed.path.rsplit(".", 1)[-1].lower() if "." in parsed.path else ""
    if extension in DIRECT_VIDEO_EXTENSIONS:
        return value

    return None


def _drive_file_id(parsed) -> str | None:
    parts = [part for part in parsed.path.split("/") if part]
    if "d" in parts:
        index = parts.index("d")
        if index + 1 < len(parts):
            candidate = parts[index + 1]
            if _is_valid_id(candidate):
                return candidate

    query_id = parse_qs(parsed.query).get("id", [""])[0]
    if _is_valid_id(query_id):
        return query_id

    return None


def _is_valid_id(value: str) -> bool:
    return bool(value) and all(char.isalnum() or char in "-_" for char in value)


def _download(url: str) -> bytes | None:
    try:
        with httpx.Client(
            follow_redirects=True,
            timeout=60.0,
            headers={
                "User-Agent": "Mozilla/5.0 (MyParwis video importer)",
                "Accept": "video/mp4,video/webm,*/*",
            },
        ) as client:
            response = client.get(url)
    except httpx.HTTPError:
        return None

    if response.status_code != 200:
        return None

    return response.content


def _detect_extension(body: bytes) -> str | None:
    # WebM/Matroska starts with the EBML magic bytes.
    if body.startswith(b"\x1a\x45\xdf\xa3"):
        return "webm"

    # MP4/MOV stores the "ftyp" box near the beginning of the file.
    if len(body) >= 12 and body[4:8] == b"ftyp":
        return "mp4"

    return None


def import_bus_video(bus: Bus, *, replace: bool = False) -> bool:
    """Download an admin-provided video URL into local storage.

    The hero needs a same-origin/local file to autoplay reliably: browsers
    block direct Google Drive playback (ORB). Returns ``True`` when a new
    local file was written and ``bus.video_path`` updated (the caller still
    has to commit the session).
    """
    url = direct_video_url(bus.video_url)
    if url is None:
        return False

    current = bus.video_path
    if current and not replace and (storage_root() / current).is_file():
        return False

    body = _download(url)
    if not body or len(body) > settings.max_video_bytes:
        return False

    extension = _detect_extension(body)
    if extension is None:
        return False

    target_dir = storage_root() / "bus-videos"
    target_dir.mkdir(parents=True, exist_ok=True)
    name = f"{uuid4().hex}.{extension}"
    (target_dir / name).write_bytes(body)

    bus.video_path = f"bus-videos/{name}"

    if replace and current and current != bus.video_path:
        delete_file(current)

    return True
