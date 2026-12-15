from pydantic import BaseModel, Field
from typing import Optional
from uuid import UUID


class LoginRequest(BaseModel):
    email: str
    password: str


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    user: dict


class RefreshRequest(BaseModel):
    refresh_token: str


class LogoutRequest(BaseModel):
    """Запрос на выход — передаётся refresh_token для инвалидации."""
    refresh_token: str


class BiometricRegisterRequest(BaseModel):
    """Регистрация устройства и его публичного ключа ECDSA P-256."""
    device_id: str = Field(min_length=1, max_length=128)
    device_type: str = Field(default="android", max_length=32)
    public_key: str = Field(min_length=32, max_length=2048)


class BiometricChallengeRequest(BaseModel):
    """Запрос одноразового challenge для биометрической авторизации."""
    device_id: str = Field(min_length=1, max_length=128)


class BiometricLoginRequest(BaseModel):
    """Биометрическая авторизация по подписи challenge ключом устройства."""
    device_id: str = Field(min_length=1, max_length=128)
    challenge: str = Field(min_length=1, max_length=255)
    signature: str = Field(min_length=16, max_length=2048)
