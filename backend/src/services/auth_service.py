"""AuthService — бизнес-логика аутентификации."""

from datetime import datetime, timezone, timedelta
from typing import Optional, Tuple, List, Dict, Any
from uuid import UUID, uuid4

from jose import jwt

from ..config import settings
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
from ..models.user import User, UserRoleEntry


class BiometricStore:
    """In-memory хранилище для биометрических устройств и challenge."""

    def __init__(self):
        # device_id -> {user_id, device_type, registered_at, last_login_at, challenge}
        self._devices: Dict[str, Dict[str, Any]] = {}

    def register_device(self, device_id: str, device_type: str, user_id: str) -> None:
        self._devices[device_id] = {
            "user_id": user_id,
            "device_type": device_type,
            "registered_at": datetime.utcnow().isoformat(),
            "last_login_at": None,
            "challenge": None,
        }

    def get_device(self, device_id: str) -> Optional[Dict[str, Any]]:
        return self._devices.get(device_id)

    def set_challenge(self, device_id: str, challenge: str) -> None:
        if device_id in self._devices:
            self._devices[device_id]["challenge"] = challenge

    def get_challenge(self, device_id: str) -> Optional[str]:
        if device_id in self._devices:
            return self._devices[device_id].get("challenge")

    def update_last_login(self, device_id: str) -> None:
        if device_id in self._devices:
            self._devices[device_id]["last_login_at"] = datetime.utcnow().isoformat()

    def cleanup_expired(self) -> None:
        """Очистка challenge старше 5 минут."""
        now = datetime.utcnow()
        for device_id, data in self._devices.items():
            if data.get("challenge"):
                challenge_time_str = data["challenge"].split("|")[
                    -1
                ]  # format: "nonce|iso_timestamp"
                try:
                    challenge_time = datetime.fromisoformat(challenge_time_str)
                    if (now - challenge_time).total_seconds() > 300:
                        data["challenge"] = None
                except (ValueError, IndexError):
                    data["challenge"] = None


# Singleton instance
_biometric_store: Optional[BiometricStore] = None


def get_biometric_store() -> BiometricStore:
    global _biometric_store
    if _biometric_store is None:
        _biometric_store = BiometricStore()
    return _biometric_store


class AuthService:
    """Сервис аутентификации и управления сессиями."""

    def __init__(self, user_repo: UserRepository):
        self.user_repo = user_repo
        self.blacklist = get_blacklist()

    @staticmethod
    def _compute_scope(user) -> tuple[str, str | None, str | None]:
        """Вычислить scope пользователя из его ролей.

        Возвращает (scope_level, organization_id, enterprise_id).

        Административный scope выдаётся ТОЛЬКО при наличии роли 'admin'.
        Роль с неадминистративным именем никогда не получает scope 'admin',
        даже если в БД у неё случайно проставлен scope_level='admin'.
        """
        scope_level = "department"
        organization_id: str | None = None
        enterprise_id: str | None = None

        for ur in user.user_roles:
            if not hasattr(ur, 'scope_level'):
                continue
            if ur.role == "admin":
                return "admin", None, None
            if ur.scope_level == "organization" and not organization_id:
                scope_level = "organization"
                organization_id = str(ur.organization_id) if ur.organization_id else None
            elif ur.scope_level == "enterprise" and not enterprise_id:
                scope_level = "enterprise"
                enterprise_id = str(ur.enterprise_id) if ur.enterprise_id else None
            elif ur.scope_level == "department" and not enterprise_id:
                scope_level = "department"
                enterprise_id = str(ur.enterprise_id) if ur.enterprise_id else None

        return scope_level, organization_id, enterprise_id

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

        roles = [ur.role for ur in user.user_roles] if user.user_roles else []

        # Определяем scope пользователя
        scope_level, organization_id, enterprise_id = self._compute_scope(user)

        # Создаём токены
        access_token = create_access_token(
            data={
                "sub": str(user.id),
                "roles": roles,
                "scope_level": scope_level,
                "organization_id": organization_id,
                "enterprise_id": enterprise_id,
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
        scope_level, organization_id, enterprise_id = self._compute_scope(user)

        new_access = create_access_token(
            data={
                "sub": str(user.id),
                "roles": roles,
                "scope_level": scope_level,
                "organization_id": organization_id,
                "enterprise_id": enterprise_id,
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

    async def register_biometric_device(
        self, device_id: str, device_type: str, user_id: UUID
    ) -> None:
        """Зарегистрировать устройство для биометрической авторизации."""
        user = await self.user_repo.get_by_id(user_id)
        if not user or not user.is_active:
            raise ValueError("Пользователь не найден или заблокирован")

        store = get_biometric_store()
        store.register_device(device_id, device_type, str(user_id))

    async def get_biometric_challenge(self, device_id: str) -> Optional[str]:
        """Получить challenge для биометрической авторизации."""
        store = get_biometric_store()
        device = store.get_device(device_id)
        if not device:
            return None

        # Генерируем challenge: "nonce|timestamp"
        nonce = str(uuid4())
        timestamp = datetime.utcnow().isoformat()
        challenge = f"{nonce}|{timestamp}"

        store.set_challenge(device_id, challenge)
        return challenge

    async def biometric_login(
        self, device_id: str, timestamp: int
    ) -> Optional[Dict[str, Any]]:
        """
        Биометрическая авторизация по challenge.
        timestamp — время биометрической аутентификации на устройстве (UNIX epoch ms).
        """
        import time

        store = get_biometric_store()

        # Проверяем, что устройство зарегистрировано
        device = store.get_device(device_id)
        if not device:
            return None

        # Проверяем, что challenge существует
        challenge = store.get_challenge(device_id)
        if not challenge:
            return None

        # Извлекаем timestamp из challenge и проверяем что challenge не старше 30 секунд
        try:
            challenge_parts = challenge.split("|")
            if len(challenge_parts) != 2:
                return None
            challenge_time = datetime.fromisoformat(challenge_parts[1])
            if (datetime.utcnow() - challenge_time).total_seconds() > 30:
                return None
        except (ValueError, IndexError):
            return None

        # Проверяем, что timestamp с устройства не старше 10 секунд
        device_time_sec = timestamp / 1000.0
        now_sec = time.time()
        if abs(now_sec - device_time_sec) > 10:
            return None

        # Проверяем, что не было входа раньше чем 10 секунд назад
        if device.get("last_login_at"):
            last_login = datetime.fromisoformat(device["last_login_at"])
            if (datetime.utcnow() - last_login).total_seconds() < 10:
                raise ValueError("Подождите перед повторной попыткой входа")

        # Получаем пользователя
        user_id = UUID(device["user_id"])
        user = await self.user_repo.get_with_roles(user_id)
        if not user or not user.is_active:
            return None

        # Создаём токены
        roles = [ur.role for ur in user.user_roles] if user.user_roles else []
        scope_level, organization_id, enterprise_id = self._compute_scope(user)

        access_token = create_access_token(
            data={
                "sub": str(user.id),
                "roles": roles,
                "scope_level": scope_level,
                "organization_id": organization_id,
                "enterprise_id": enterprise_id,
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
                "pv": password_fingerprint(user.password_hash),
            },
        )

        # Обновляем last_login и очищаем challenge
        store.update_last_login(device_id)
        store.set_challenge(device_id, "")

        return {
            "user": self._user_to_dict(user),
            "access_token": access_token,
            "refresh_token": refresh_tok,
            "token_type": "Bearer",
        }

    def _user_to_dict(self, user: User) -> Dict[str, Any]:
        """Преобразовать пользователя в словарь."""
        scope_level, organization_id, enterprise_id = self._compute_scope(user)

        return {
            "id": str(user.id),
            "email": user.email,
            "full_name": user.full_name,
            "phone": getattr(user, "phone", None),
            "manager_email": user.manager_email,
            "is_active": user.is_active,
            "last_login": getattr(user, "last_login", None),
            "created_at": user.created_at.isoformat() if user.created_at else None,
            "roles": [ur.role for ur in (user.user_roles or [])],
            "user_roles": [
                {
                    "id": str(ur.id),
                    "role": ur.role,
                    "enterprise_id": str(ur.enterprise_id) if ur.enterprise_id else None,
                    "organization_id": str(ur.organization_id) if ur.organization_id else None,
                    "scope_level": ur.scope_level,
                }
                for ur in (user.user_roles or [])
            ],
            "scope_level": scope_level,
            "organization_id": organization_id,
            "enterprise_id": enterprise_id,
        }
