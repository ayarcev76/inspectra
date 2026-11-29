from pydantic import BaseModel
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
    refresh_id: Optional[str] = None


class LogoutRequest(BaseModel):
    """Запрос на выход — передаётся refresh_token для инвалидации."""
    refresh_token: str
    refresh_id: Optional[str] = None


class BiometricRegisterRequest(BaseModel):
    """Регистрация устройства для биометрии."""
    device_id: str
    device_type: str = "android"


class BiometricChallengeRequest(BaseModel):
    """Запрос challenge для биометрической авторизации."""
    device_id: str


class BiometricLoginRequest(BaseModel):
    """Биометрическая авторизация по challenge."""
    device_id: str
    timestamp: int
