from pydantic import BaseModel, Field, model_validator
from typing import Optional
from datetime import datetime
from uuid import UUID


class RegistrationRequestCreate(BaseModel):
    """Заявка на регистрацию от нового пользователя."""
    full_name: str = Field(..., min_length=1, max_length=255)
    email: str
    manager_email: Optional[str] = None
    password: str = Field(..., min_length=6, max_length=128)
    password_confirm: str

    @model_validator(mode='before')
    @classmethod
    def check_passwords(cls, data):
        if isinstance(data, dict):
            if data.get('password') != data.get('password_confirm'):
                raise ValueError('Пароли не совпадают')
        return data


class RegistrationRequestOut(BaseModel):
    """Ответ с данными заявки."""
    id: UUID
    full_name: str
    email: str
    manager_email: Optional[str] = None
    status: str
    rejected_reason: Optional[str] = None
    approved_by_id: Optional[UUID] = None
    approved_at: Optional[str] = None
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class RegistrationRequestUpdate(BaseModel):
    """Обновление данных заявки (исправление email/full_name перед одобрением)."""
    full_name: Optional[str] = None
    email: Optional[str] = None
    manager_email: Optional[str] = None


class RegistrationRequestReject(BaseModel):
    """Отклонение заявки."""
    reason: Optional[str] = None


class RegistrationRequestListResponse(BaseModel):
    total: int
    skip: int
    limit: int
    items: list[RegistrationRequestOut]
