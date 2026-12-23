from pydantic_settings import BaseSettings
from typing import List, Union

from pydantic import field_validator

WEAK_JWT_SECRETS = {
    "",
    "secret",
    "changeme",
    "change-me",
    "change-me-in-production",
    "jwt-secret",
    "change-me-in-production-use-python-mc-secret-gen.py",
}


class Settings(BaseSettings):
    DATABASE_URL: str = "postgresql+asyncpg://inspectra:inspectra_pass@localhost:5432/inspectra"
    REDIS_URL: str = "redis://localhost:6379/0"
    MINIO_ENDPOINT: str = "localhost:9000"
    # Публичный адрес MinIO для построения ссылок на файлы (если пусто — используется MINIO_ENDPOINT).
    # Для локальной разработки: localhost:9000; для прода: домен.
    MINIO_PUBLIC_ENDPOINT: str = ""
    MINIO_SECURE: bool = False
    MINIO_BUCKET: str = "inspectra"
    MINIO_ACCESS_KEY: str = "minio"
    MINIO_SECRET_KEY: str = "minio123"
    JWT_SECRET: str
    JWT_ALGORITHM: str = "HS256"
    JWT_ACCESS_TOKEN_MINUTES: int = 15
    JWT_REFRESH_TOKEN_DAYS: int = 7
    # Биометрический вход: подпись одноразового challenge ключом устройства
    # (ECDSA P-256 в Android Keystore / iOS Secure Enclave). Можно выключить флагом.
    BIOMETRIC_ENABLED: bool = True
    # Медиа: разрешённые форматы и лимиты проверяются на уровне приложения.
    MAX_PHOTO_SIZE_MB: int = 10
    MAX_PHOTOS_PER_ANSWER: int = 10
    # Уведомления выключены, пока не настроены SMTP/FCM.
    NOTIFICATIONS_ENABLED: bool = False
    SMTP_HOST: str = ""
    SMTP_PORT: int = 587
    SMTP_USER: str = ""
    SMTP_PASSWORD: str = ""
    SMTP_FROM: str = ""
    SMTP_STARTTLS: bool = True
    # Push-уведомления (Web Push + мобильные через FCM HTTP v1)
    PUSH_NOTIFICATIONS_ENABLED: bool = True
    VAPID_PUBLIC_KEY: str = ""
    VAPID_PRIVATE_KEY: str = ""
    VAPID_SUBJECT: str = "mailto:admin@inspectra.ru"
    FCM_PROJECT_ID: str = ""
    FCM_SERVICE_ACCOUNT_FILE: str = ""
    FCM_SERVICE_ACCOUNT_JSON: str = ""
    FCM_SERVER_KEY: str = ""
    CORS_ORIGINS: Union[List[str], str] = ["http://localhost", "http://localhost:5173", "http://localhost:3000"]
    debug: bool = False
    api_port: int = 8000

    @field_validator("CORS_ORIGINS", mode="before")
    @classmethod
    def parse_cors_origins(cls, v):
        if isinstance(v, list):
            return v
        if isinstance(v, str):
            return [origin.strip() for origin in v.split(",") if origin.strip()]
        return v

    @field_validator("JWT_SECRET")
    @classmethod
    def validate_jwt_secret(cls, v: str) -> str:
        normalized = v.strip().lower()
        if normalized in WEAK_JWT_SECRETS or "change-me" in normalized or normalized.startswith("changeme"):
            raise ValueError(
                "JWT_SECRET is set to a placeholder value. "
                "Generate a unique secret: python -c \"import secrets; print(secrets.token_urlsafe(48))\""
            )
        if len(v) < 32:
            raise ValueError(
                f"JWT_SECRET must be at least 32 characters long (got {len(v)}). "
                "Generate a unique secret: python -c \"import secrets; print(secrets.token_urlsafe(48))\""
            )
        return v

    model_config = {
        "env_file": ".env",
        "extra": "ignore"
    }


settings = Settings()
