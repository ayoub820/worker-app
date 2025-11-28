# safety_server/core/config.py
"""
Configuration – Pydantic v2 settings
Loads environment variables with safe defaults
"""
from pydantic_settings import BaseSettings
from typing import Optional, List
from pydantic import field_validator
from pathlib import Path
import firebase_admin
from firebase_admin import credentials, messaging


class Settings(BaseSettings):
    # ------------------------------------------------------------------
    # Application
    # ------------------------------------------------------------------
    APP_NAME: str = "IAS Challenge API"
    APP_VERSION: str = "1.0.0"
    DEBUG: bool = True

    # ------------------------------------------------------------------
    # Database – forced async
    # ------------------------------------------------------------------
    DATABASE_URL: str = f"sqlite+aiosqlite:///{Path(__file__).parent.resolve() / 'safety.db'}"

    # ------------------------------------------------------------------
    # Security
    # ------------------------------------------------------------------
    SECRET_KEY: str = "your-secret-key-change-this-in-production"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30
    REFRESH_TOKEN_EXPIRE_DAYS: int = 7

    # ------------------------------------------------------------------
    # Edge Device Authentication
    # ------------------------------------------------------------------
    EDGE_DEVICE_API_KEY: str = "123456"

    # ------------------------------------------------------------------
    # Firebase Cloud Messaging
    # ------------------------------------------------------------------
    FCM_SERVER_KEY: Optional[str] = "BHBKz9z7dZl0Rb_JM95nAl14awOIxn8Boqmx5xroFKNeSCYSE7Mof5ouMyPZIQGu87zONkvZ6uS5IOvXDCSLpcs"
    FCM_ENABLED: bool = True

    # ------------------------------------------------------------------
    # CORS
    # ------------------------------------------------------------------
    CORS_ORIGINS: List[str] = ["*"]

    # ------------------------------------------------------------------
    # File Upload
    # ------------------------------------------------------------------
    UPLOAD_DIR: str = "./uploads/evidence"
    MAX_UPLOAD_SIZE: int = 10 * 1024 * 1024  # 10 MB

    # ------------------------------------------------------------------
    # Pydantic v2 config
    # ------------------------------------------------------------------
    model_config = {"env_file": ".env", "case_sensitive": True}

    # ------------------------------------------------------------------
    # Validators
    # ------------------------------------------------------------------
    @field_validator("DATABASE_URL", mode="before")
    @classmethod
    def force_async_sqlite(cls, v: str) -> str:
        """Ensure SQLite uses aiosqlite driver for async"""
        if v.startswith("sqlite:///"):
            return v.replace("sqlite:///", "sqlite+aiosqlite:///")
        return v

    # ------------------------------------------------------------------
    # Helper properties
    # ------------------------------------------------------------------
    @property
    def ALLOWED_ORIGINS(self) -> List[str]:
        return self.CORS_ORIGINS

    @property
    def REFRESH_TOKEN_EXPIRE_MINUTES(self) -> int:
        return self.REFRESH_TOKEN_EXPIRE_DAYS * 24 * 60


# ---------- Firebase ----------
cred = credentials.Certificate("service-account.json")
firebase_admin.initialize_app(cred)
# singleton
settings = Settings()
