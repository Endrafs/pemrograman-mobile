from __future__ import annotations

from pathlib import Path
from uuid import uuid4

from ..config import settings
from ..errors import ApiError

ALLOWED_EXTENSIONS = {"jpg", "jpeg", "png", "webp"}
CONTENT_TYPE_EXTENSIONS = {
    "image/jpeg": "jpg",
    "image/jpg": "jpg",
    "image/png": "png",
    "image/webp": "webp",
}

ALLOWED_VIDEO_EXTENSIONS = {"mp4", "webm"}
VIDEO_CONTENT_TYPE_EXTENSIONS = {
    "video/mp4": "mp4",
    "video/webm": "webm",
}


def storage_root() -> Path:
    root = Path(settings.storage_root)
    root.mkdir(parents=True, exist_ok=True)
    return root


def _looks_like_image(data: bytes, extension: str) -> bool:
    if extension in {"jpg", "jpeg"}:
        return data.startswith(b"\xff\xd8\xff")
    if extension == "png":
        return data.startswith(b"\x89PNG\r\n\x1a\n")
    if extension == "webp":
        return len(data) >= 12 and data[:4] == b"RIFF" and data[8:12] == b"WEBP"
    return False


def _looks_like_video(data: bytes, extension: str) -> bool:
    if extension == "mp4":
        # Kotak `ftyp` berada di offset 4 pada hampir semua berkas MP4.
        return len(data) >= 12 and data[4:8] == b"ftyp"
    if extension == "webm":
        return data.startswith(b"\x1aE\xdf\xa3")
    return False


def save_upload(
    data: bytes,
    *,
    filename: str | None,
    content_type: str | None,
    folder: str,
    field_label: str = "Berkas",
) -> str:
    if not data:
        raise ApiError(422, f"{field_label} wajib diunggah.", {folder: [f"{field_label} wajib diunggah."]})

    if len(data) > settings.max_upload_bytes:
        limit_mb = settings.max_upload_bytes // (1024 * 1024)
        message = f"Ukuran {field_label.lower()} maksimal {limit_mb} MB."
        raise ApiError(422, message, {"proof": [message]})

    extension = ""
    if filename and "." in filename:
        extension = filename.rsplit(".", 1)[1].lower()
    if extension not in ALLOWED_EXTENSIONS:
        extension = CONTENT_TYPE_EXTENSIONS.get((content_type or "").lower(), "")

    if extension not in ALLOWED_EXTENSIONS:
        message = f"Format {field_label.lower()} harus JPG, PNG, atau WEBP."
        raise ApiError(422, message, {"proof": [message]})

    if not _looks_like_image(data, extension):
        message = f"{field_label} harus berupa gambar yang valid."
        raise ApiError(422, message, {"proof": [message]})

    target_dir = storage_root() / folder
    target_dir.mkdir(parents=True, exist_ok=True)

    name = f"{uuid4().hex}.{extension}"
    (target_dir / name).write_bytes(data)

    return f"{folder}/{name}"


def save_video_upload(
    data: bytes,
    *,
    filename: str | None,
    content_type: str | None,
    folder: str,
    field_label: str = "Video",
) -> str:
    if not data:
        raise ApiError(422, f"{field_label} wajib diunggah.", {folder: [f"{field_label} wajib diunggah."]})

    if len(data) > settings.max_video_bytes:
        limit_mb = settings.max_video_bytes // (1024 * 1024)
        message = f"Ukuran {field_label.lower()} maksimal {limit_mb} MB."
        raise ApiError(422, message, {"video": [message]})

    extension = ""
    if filename and "." in filename:
        extension = filename.rsplit(".", 1)[1].lower()
    if extension not in ALLOWED_VIDEO_EXTENSIONS:
        extension = VIDEO_CONTENT_TYPE_EXTENSIONS.get((content_type or "").lower(), "")

    if extension not in ALLOWED_VIDEO_EXTENSIONS:
        message = f"Format {field_label.lower()} harus MP4 atau WebM."
        raise ApiError(422, message, {"video": [message]})

    if not _looks_like_video(data, extension):
        message = f"{field_label} harus berupa berkas video yang valid."
        raise ApiError(422, message, {"video": [message]})

    target_dir = storage_root() / folder
    target_dir.mkdir(parents=True, exist_ok=True)

    name = f"{uuid4().hex}.{extension}"
    (target_dir / name).write_bytes(data)

    return f"{folder}/{name}"


def delete_file(relative_path: str | None) -> None:
    if not relative_path:
        return
    path = storage_root() / relative_path
    try:
        path.unlink(missing_ok=True)
    except OSError:
        pass
