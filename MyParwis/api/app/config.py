from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent
PROJECT_DIR = BASE_DIR.parent


def _load_env_file(path: Path) -> None:
    """Load a Laravel-style .env without adding a python-dotenv dependency."""
    if not path.is_file():
        return

    for raw_line in path.read_text(encoding="utf-8", errors="ignore").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        if line.startswith("export "):
            line = line[7:].strip()
        key, value = line.split("=", 1)
        key = key.strip()
        value = value.strip()
        if not key or key in os.environ:
            continue
        if len(value) >= 2 and value[0] == value[-1] and value[0] in {'"', "'"}:
            value = value[1:-1]
        os.environ[key] = value


# api/.env wins, then backend/.env supplies Laravel's database and Midtrans keys.
_load_env_file(BASE_DIR / ".env")
_load_env_file(PROJECT_DIR / "backend" / ".env")


def _env_bool(name: str, default: bool = False) -> bool:
    raw = os.getenv(name)
    if raw is None:
        return default
    return raw.strip().lower() in {"1", "true", "yes", "on"}


def _storage_path() -> Path:
    raw = os.getenv("STORAGE_ROOT")
    if not raw:
        return PROJECT_DIR / "backend" / "storage" / "app" / "public"
    path = Path(raw)
    if not path.is_absolute():
        path = (BASE_DIR / path).resolve()
    return path


@dataclass(frozen=True)
class Settings:
    app_name: str = os.getenv("APP_NAME", "MyParwis API")
    database_url: str = os.getenv(
        "DATABASE_URL",
        "mysql+pymysql://myparwis:myparwis@127.0.0.1:3307/myparwis?charset=utf8mb4",
    )
    storage_root: Path = _storage_path()
    public_base_url: str = os.getenv("PUBLIC_BASE_URL", "http://127.0.0.1:8000").rstrip("/")
    midtrans_server_key: str = os.getenv("MIDTRANS_SERVER_KEY", "")
    midtrans_client_key: str = os.getenv("MIDTRANS_CLIENT_KEY", "")
    midtrans_is_production: bool = _env_bool("MIDTRANS_IS_PRODUCTION", False)
    cors_origins: str = os.getenv("CORS_ORIGINS", "*")
    max_upload_bytes: int = int(os.getenv("MAX_UPLOAD_BYTES", str(8 * 1024 * 1024)))
    max_video_bytes: int = int(os.getenv("MAX_VIDEO_BYTES", str(50 * 1024 * 1024)))
    # JWT (pertemuan 10). Ganti lewat `JWT_SECRET` di backend/.env atau api/.env.
    # Bila kosong, kunci pengembangan dipakai agar aplikasi tetap jalan.
    jwt_secret: str = os.getenv("JWT_SECRET", "").strip() or (
        "kunci-pengembangan-myparwis-jangan-dipakai-di-produksi"
    )
    jwt_algorithm: str = os.getenv("JWT_ALGORITHM", "HS256")
    access_token_minutes: int = int(os.getenv("JWT_ACCESS_TOKEN_MINUTES", "1440"))

    # Login Google. Isi daftar OAuth Client ID yang boleh dipakai aplikasi
    # (dipisah koma): Web/server client, iOS client, dan Android client bila
    # token dikirim dari platform tersebut. `aud` pada ID token Google harus
    # cocok dengan salah satu nilai di sini.
    google_client_ids: str = os.getenv("GOOGLE_CLIENT_IDS", "")

    @property
    def midtrans_configured(self) -> bool:
        return bool(self.midtrans_server_key.strip())

    @property
    def midtrans_client_configured(self) -> bool:
        return bool(self.midtrans_client_key.strip())

    @property
    def midtrans_mode(self) -> str:
        return "sandbox" if self.midtrans_configured else "simulation"

    @property
    def google_client_id_set(self) -> set[str]:
        return {
            client_id.strip()
            for client_id in self.google_client_ids.split(",")
            if client_id.strip()
        }

    @property
    def midtrans_snap_url(self) -> str:
        host = "app.midtrans.com" if self.midtrans_is_production else "app.sandbox.midtrans.com"
        return f"https://{host}/snap/v1/transactions"

    @property
    def midtrans_api_base_url(self) -> str:
        host = "api.midtrans.com" if self.midtrans_is_production else "api.sandbox.midtrans.com"
        return f"https://{host}"


settings = Settings()
