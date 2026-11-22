from pydantic_settings import BaseSettings
from typing import List, Union

from pydantic import field_validator


class Settings(BaseSettings):
    DATABASE_URL: str = "postgresql+asyncpg://inspectra:inspectra_pass@localhost:5432/inspectra"
    REDIS_URL: str = "redis://localhost:6379/0"
    MINIO_ENDPOINT: str = "localhost:9000"
    MINIO_ACCESS_KEY: str = "minio"
    MINIO_SECRET_KEY: str = "minio123"
    JWT_SECRET: str = "CHANGE-ME-in-production-use-python-mc-secret-gen.py"
    JWT_ALGORITHM: str = "HS256"
    JWT_ACCESS_TOKEN_MINUTES: int = 15
    JWT_REFRESH_TOKEN_DAYS: int = 7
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

    model_config = {
        "env_file": ".env",
        "extra": "ignore"
    }


settings = Settings()
