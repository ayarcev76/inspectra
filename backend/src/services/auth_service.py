"""AuthService — бизнес-логика аутентификации."""

import secrets
from datetime import datetime, timezone, timedelta
from typing import Optional, Tuple, List, Dict, Any
from uuid import UUID, uuid4

from jose import jwt
from sqlalchemy import select

from ..config import settings
from ..core.biometric_crypto import validate_ec_public_key, verify_ec_signature
from ..core.security import (
    hash_password,
    verify_password,
    password_fingerprint,
    validate_password_strength,
    create_access_token,
    create_refresh_token,
)
from ..core.token_blacklist import get_blacklist
from ..repositories.user_repo import UserRepository
from ..models.biometric import BiometricDevice
from ..models.user import User, UserRoleEntry


class BiometricDeviceConflict(ValueError):
    """Устройство уже привязано к другому пользователю."""


BIOMETRIC_CHALLENGE_TTL_SECONDS = 60
BIOMETRIC_PROTOCOL_PREFIX = "inspectra-biometric-v1"


class AuthService:
    """Сервис аутентификации и управления сессиями."""

    def __init__(self, user_repo: UserRepository):
        self.user_repo = user_repo
        self.blacklist = get_blacklist()

    @staticmethod
    def _compute_scope(user) -> tuple[str, str | None, str | None, str | None, str | None]:
        """Вычислить scope пользователя из его ролей.

        Возвращает (scope_level, organization_id, enterprise_id,
        department_id, contractor_organization_id).

        Административный scope выдаётся ТОЛЬКО при наличии роли 'admin'.
        Роль с неадминистративным именем никогда не получает scope 'admin',
        даже если в БД у неё случайно проставлен scope_level='admin'.
        """
        scope_level = "department"
        organization_id: str | None = None
        enterprise_id: str | None = None
        department_id: str | None = None
        contractor_organization_id: str | None = None

        for ur in (user.user_roles or []):
            if not hasattr(ur, 'scope_level'):
                continue
            if ur.role == "admin":
                return "admin", None, None, None, None
            if ur.role == "contractor":
                cid = getattr(ur, "contractor_organization_id", None)
                if cid:
                    contractor_organization_id = str(cid)
                    scope_level = "organization"
                continue
            if ur.scope_level == "organization" and not organization_id:
                scope_level = "organization"
                organization_id = str(ur.organization_id) if ur.organization_id else None
            elif ur.scope_level == "enterprise" and not enterprise_id:
                scope_level = "enterprise"
                enterprise_id = str(ur.enterprise_id) if ur.enterprise_id else None
            elif ur.scope_level == "department" and not department_id:
                scope_level = "department"
                enterprise_id = str(ur.enterprise_id) if ur.enterprise_id else enterprise_id
                department_id = str(ur.department_id) if ur.department_id else None

        return scope_level, organization_id, enterprise_id, department_id, contractor_organization_id

    async def login(
        self,
        email: str,
        password: str,
    ) -> Tuple[Dict[str, Any], Dict[str, Any]]:
        """
        Выполнить вход.
        Возвращает (user_dict, tokens).
        """
        user = await self.user_repo.get_by_email(email)
        if not user or not user.is_active:
            raise ValueError("Неверный email или пароль")
        if not verify_password(password, user.password_hash):
            raise ValueError("Неверный email или пароль")

        user.last_login = datetime.now(timezone.utc)
        roles = [ur.role for ur in user.user_roles] if user.user_roles else []

        # Определяем scope пользователя
        scope_level, organization_id, enterprise_id, department_id, contractor_organization_id = self._compute_scope(user)

        # Создаём токены
        access_token = create_access_token(
            data={
                "sub": str(user.id),
                "roles": roles,
                "scope_level": scope_level,
                "organization_id": organization_id,
                "enterprise_id": enterprise_id,
                "department_id": department_id,
                "contractor_organization_id": contractor_organization_id,
                "pv": password_fingerprint(user.password_hash),
            },
        )
        refresh_tok = create_refresh_token(
            data={
                "sub": str(user.id),
                "roles": roles,
                "scope_level": scope_level,
                "organization_id": organization_id,
                "enterprise_id": enterprise_id,
                "department_id": department_id,
                "contractor_organization_id": contractor_organization_id,
                "pv": password_fingerprint(user.password_hash),
            },
        )

        return {
            "user": self._user_to_dict(user),
            "access_token": access_token,
            "refresh_token": refresh_tok,
            "token_type": "Bearer",
        }

    async def refresh(
        self,
        refresh_token: str,
    ) -> Tuple[Dict[str, Any], Dict[str, Any]]:
        """
        Обновить токены (rotation).
        Старый refresh-токен блокируется.
        """
        from jose import JWTError, jwt as jose_jwt

        if self.blacklist.is_blacklisted(refresh_token):
            raise ValueError("Недействительный refresh-токен")

        try:
            payload = jose_jwt.decode(
                refresh_token, settings.JWT_SECRET, algorithms=[settings.JWT_ALGORITHM]
            )
        except JWTError:
            raise ValueError("Недействительный refresh-токен")

        if payload.get("typ") != "refresh":
            raise ValueError("Недействительный refresh-токен")

        user_id = payload.get("sub")
        if not user_id:
            raise ValueError("Недействительный refresh-токен")

        user = await self.user_repo.get_with_roles(UUID(user_id))
        if not user or not user.is_active:
            raise ValueError("Пользователь не найден или заблокирован")

        if payload.get("pv") != password_fingerprint(user.password_hash):
            raise ValueError("Сессия недействительна, войдите заново")

        # Блокируем старый refresh-токен до его реального истечения
        import time
        self.blacklist.add(refresh_token, float(payload.get("exp") or (time.time() + 7 * 24 * 3600)))

        # Создаём новые токены
        roles = [ur.role for ur in user.user_roles] if user.user_roles else []
        scope_level, organization_id, enterprise_id, department_id, contractor_organization_id = self._compute_scope(user)

        new_access = create_access_token(
            data={
                "sub": str(user.id),
                "roles": roles,
                "scope_level": scope_level,
                "organization_id": organization_id,
                "enterprise_id": enterprise_id,
                "department_id": department_id,
                "contractor_organization_id": contractor_organization_id,
                "pv": password_fingerprint(user.password_hash),
            },
        )
        new_refresh = create_refresh_token(
            data={
                "sub": str(user.id),
                "roles": roles,
                "scope_level": scope_level,
                "organization_id": organization_id,
                "enterprise_id": enterprise_id,
                "department_id": department_id,
                "contractor_organization_id": contractor_organization_id,
                "pv": password_fingerprint(user.password_hash),
            },
        )

        return {
            "user": self._user_to_dict(user),
            "access_token": new_access,
            "refresh_token": new_refresh,
            "token_type": "Bearer",
        }

    async def logout(self, refresh_token: str, access_token: Optional[str] = None) -> None:
        """Завершить сессию: отозвать refresh и, если передан, access-токен."""
        from jose import JWTError, jwt as jose_jwt
        import time

        try:
            payload = jose_jwt.decode(
                refresh_token, settings.JWT_SECRET, algorithms=[settings.JWT_ALGORITHM]
            )
        except JWTError:
            raise ValueError("Недействительный refresh-токен")

        if payload.get("typ") != "refresh":
            raise ValueError("Недействительный refresh-токен")

        self.blacklist.add(
            refresh_token,
            float(payload.get("exp") or (time.time() + 7 * 24 * 3600)),
        )

        if access_token:
            try:
                access_payload = jose_jwt.decode(
                    access_token,
                    settings.JWT_SECRET,
                    algorithms=[settings.JWT_ALGORITHM],
                    options={"verify_exp": False},
                )
            except JWTError:
                return
            if access_payload.get("typ") == "access":
                self.blacklist.add(
                    access_token,
                    float(access_payload.get("exp") or (time.time() + 15 * 60)),
                )

    async def register(
        self,
        email: str,
        password: str,
        full_name: str,
        roles: Optional[List[str]] = None,
        manager_email: Optional[str] = None,
    ) -> Dict[str, Any]:
        """Создать пользователя."""
        validate_password_strength(password)
        if await self.user_repo.email_exists(email):
            raise ValueError("Пользователь с таким email уже существует")

        password_hashed = hash_password(password)
        user = await self.user_repo.create_with_roles(
            email=email,
            password_hash=password_hashed,
            full_name=full_name,
            roles=roles or [],
            manager_email=manager_email,
        )

        return {
            "user": self._user_to_dict(user),
        }

    async def get_my_profile(self, user_id: UUID) -> Dict[str, Any]:
        """Получить профиль пользователя."""
        user = await self.user_repo.get_with_roles(user_id)
        if not user:
            raise ValueError("Пользователь не найден")
        return self._user_to_dict(user)

    async def update_profile(
        self,
        user_id: UUID,
        full_name: Optional[str] = None,
        email: Optional[str] = None,
        phone: Optional[str] = None,
        manager_email: Optional[str] = None,
    ) -> Dict[str, Any]:
        """Обновить профиль."""
        user = await self.user_repo.get_with_roles(user_id)
        if not user:
            raise ValueError("Пользователь не найден")

        # Проверка email
        if email and email != user.email:
            if await self.user_repo.email_exists(email, exclude_user_id=user_id):
                raise ValueError("Email уже занят")
            user.email = email

        if full_name:
            user.full_name = full_name
        if phone:
            user.phone = phone
        if manager_email is not None:
            user.manager_email = manager_email

        return self._user_to_dict(user)

    async def change_password(
        self,
        user_id: UUID,
        current_password: str,
        new_password: str,
    ) -> None:
        """Сменить пароль."""
        validate_password_strength(new_password)

        user = await self.user_repo.get_by_id(user_id)
        if not user:
            raise ValueError("Пользователь не найден")
        if not verify_password(current_password, user.password_hash):
            raise ValueError("Неверный текущий пароль")

        user.password_hash = hash_password(new_password)

    # ---- Biometric methods ----

    async def _get_biometric_device(
        self, device_id: str
    ) -> Optional[BiometricDevice]:
        result = await self.user_repo.session.execute(
            select(BiometricDevice).where(BiometricDevice.device_id == device_id)
        )
        return result.scalar_one_or_none()

    async def register_biometric_device(
        self,
        device_id: str,
        device_type: str,
        public_key: str,
        user_id: UUID | str,
    ) -> None:
        """Зарегистрировать устройство и его публичный ключ ECDSA P-256."""
        user_uuid = user_id if isinstance(user_id, UUID) else UUID(str(user_id))
        user = await self.user_repo.get_by_id(user_uuid)
        if not user or not user.is_active:
            raise ValueError("Пользователь не найден или заблокирован")

        normalized_key = validate_ec_public_key(public_key)
        device = await self._get_biometric_device(device_id)
        if device is not None:
            if str(device.user_id) != str(user_uuid):
                raise BiometricDeviceConflict(
                    "Устройство уже привязано к другому пользователю"
                )
            device.public_key = normalized_key
            device.device_type = device_type or "android"
            device.is_active = True
            device.challenge = None
            device.challenge_expires_at = None
        else:
            self.user_repo.session.add(
                BiometricDevice(
                    device_id=device_id,
                    user_id=user_uuid,
                    device_type=device_type or "android",
                    public_key=normalized_key,
                    is_active=True,
                )
            )
        await self.user_repo.session.flush()

    async def get_biometric_challenge(
        self, device_id: str
    ) -> Optional[Dict[str, Any]]:
        """Выпустить одноразовый challenge для активного устройства."""
        device = await self._get_biometric_device(device_id)
        if device is None or not device.is_active:
            return None

        nonce = secrets.token_urlsafe(32)
        challenge = f"{BIOMETRIC_PROTOCOL_PREFIX}:{device_id}:{nonce}"
        now = datetime.now(timezone.utc)
        device.challenge = challenge
        device.challenge_expires_at = now + timedelta(
            seconds=BIOMETRIC_CHALLENGE_TTL_SECONDS
        )
        await self.user_repo.session.flush()
        return {
            "challenge": challenge,
            "expires_in": BIOMETRIC_CHALLENGE_TTL_SECONDS,
        }

    async def biometric_login(
        self, device_id: str, challenge: str, signature: str
    ) -> Optional[Dict[str, Any]]:
        """Вход по подписи одноразового challenge ключом устройства."""
        now = datetime.now(timezone.utc)
        device = await self._get_biometric_device(device_id)
        if device is None or not device.is_active:
            return None
        if not device.challenge or not device.challenge_expires_at:
            return None
        if not secrets.compare_digest(device.challenge, challenge):
            return None

        expires_at = device.challenge_expires_at
        if expires_at.tzinfo is None:
            expires_at = expires_at.replace(tzinfo=timezone.utc)
        if expires_at < now:
            return None

        if not verify_ec_signature(device.public_key, challenge, signature):
            return None

        if device.last_login_at is not None:
            last_login = device.last_login_at
            if last_login.tzinfo is None:
                last_login = last_login.replace(tzinfo=timezone.utc)
            if (now - last_login).total_seconds() < 5:
                raise ValueError("Подождите перед повторной попыткой входа")

        user = await self.user_repo.get_with_roles(device.user_id)
        if not user or not user.is_active:
            return None

        roles = [ur.role for ur in user.user_roles] if user.user_roles else []
        scope_level, organization_id, enterprise_id, department_id, contractor_organization_id = self._compute_scope(user)
        token_data = {
            "sub": str(user.id),
            "roles": roles,
            "scope_level": scope_level,
            "organization_id": organization_id,
            "enterprise_id": enterprise_id,
            "department_id": department_id,
            "contractor_organization_id": contractor_organization_id,
            "pv": password_fingerprint(user.password_hash),
        }
        access_token = create_access_token(data=token_data)
        refresh_tok = create_refresh_token(data=token_data)

        # Challenge одноразовый: после успешного входа очищаем.
        device.challenge = None
        device.challenge_expires_at = None
        device.last_login_at = now
        user.last_login = now
        await self.user_repo.session.flush()

        return {
            "user": self._user_to_dict(user),
            "access_token": access_token,
            "refresh_token": refresh_tok,
            "token_type": "Bearer",
        }

    async def revoke_biometric_device(
        self, device_id: str, user_id: UUID | str
    ) -> bool:
        """Отключить биометрическое устройство пользователя."""
        device = await self._get_biometric_device(device_id)
        if device is None or str(device.user_id) != str(user_id):
            return False
        device.is_active = False
        device.challenge = None
        device.challenge_expires_at = None
        device.last_login_at = None
        await self.user_repo.session.flush()
        return True

    def _user_to_dict(self, user: User) -> Dict[str, Any]:
        """Преобразовать пользователя в словарь."""
        scope_level, organization_id, enterprise_id, department_id, contractor_organization_id = self._compute_scope(user)
        last_login = getattr(user, "last_login", None)

        return {
            "id": str(user.id),
            "email": user.email,
            "full_name": user.full_name,
            "phone": getattr(user, "phone", None),
            "manager_email": user.manager_email,
            "is_active": user.is_active,
            "last_login": last_login.isoformat() if hasattr(last_login, "isoformat") else last_login,
            "created_at": user.created_at.isoformat() if user.created_at else None,
            "roles": [ur.role for ur in (user.user_roles or [])],
            "user_roles": [
                {
                    "id": str(ur.id),
                    "role": ur.role,
                    "enterprise_id": str(ur.enterprise_id) if ur.enterprise_id else None,
                    "organization_id": str(ur.organization_id) if ur.organization_id else None,
                    "department_id": str(getattr(ur, "department_id", None)) if getattr(ur, "department_id", None) else None,
                    "contractor_organization_id": str(getattr(ur, "contractor_organization_id", None)) if getattr(ur, "contractor_organization_id", None) else None,
                    "scope_level": ur.scope_level,
                }
                for ur in (user.user_roles or [])
            ],
            "scope_level": scope_level,
            "organization_id": organization_id,
            "enterprise_id": enterprise_id,
            "department_id": department_id,
            "contractor_organization_id": contractor_organization_id,
        }
