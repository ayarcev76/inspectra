"""AuthService — бизнес-логика аутентификации."""

from datetime import datetime, timezone, timedelta
from uuid import UUID, uuid4
from typing import Optional, Tuple, List, Dict, Any

from jose import jwt

from ..config import settings
from ..core.security import hash_password, verify_password, create_access_token, create_refresh_token
from ..core.token_blacklist import get_blacklist
from ..repositories.user_repo import UserRepository
from ..models.user import User, UserRoleEntry


class AuthService:
    """Сервис аутентификации и управления сессиями."""

    def __init__(self, user_repo: UserRepository):
        self.user_repo = user_repo
        self.blacklist = get_blacklist()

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

        # Создаём токены
        access_token = create_access_token(
            data={"sub": str(user.id), "roles": roles},
        )
        refresh_token = create_refresh_token(
            data={"sub": str(user.id), "roles": roles},
        )
        refresh_id = str(uuid4())

        return {
            "user": self._user_to_dict(user),
            "access_token": access_token,
            "refresh_token": refresh_token,
            "refresh_id": refresh_id,
            "token_type": "Bearer",
        }

    async def refresh(
        self,
        refresh_token: str,
        refresh_id: str,
    ) -> Tuple[Dict[str, Any], Dict[str, Any]]:
        """
        Обновить токены (rotation).
        Старый refresh-токен блокируется.
        """
        from jose import JWTError, jwt as jose_jwt

        try:
            payload = jose_jwt.decode(
                refresh_token, settings.JWT_SECRET, algorithms=[settings.JWT_ALGORITHM]
            )
        except JWTError:
            raise ValueError("Недействительный refresh-токен")

        user_id = payload.get("sub")
        if not user_id:
            raise ValueError("Недействительный refresh-токен")

        user = await self.user_repo.get_with_roles(UUID(user_id))
        if not user or not user.is_active:
            raise ValueError("Пользователь не найден или заблокирован")

        # Блокируем старый refresh-токен
        import time
        self.blacklist.add(refresh_id, time.time() + 7 * 24 * 3600)

        # Создаём новые токены
        roles = [ur.role for ur in user.user_roles] if user.user_roles else []
        new_access = create_access_token(
            data={"sub": str(user.id), "roles": roles},
        )
        new_refresh = create_refresh_token(
            data={"sub": str(user.id), "roles": roles},
        )
        new_refresh_id = str(uuid4())

        return {
            "user": self._user_to_dict(user),
            "access_token": new_access,
            "refresh_token": new_refresh,
            "refresh_id": new_refresh_id,
            "token_type": "Bearer",
        }

    async def logout(self, refresh_id: str) -> None:
        """Завершить сессию (заблокировать refresh-токен)."""
        import time
        self.blacklist.add(refresh_id, time.time() + 7 * 24 * 3600)

    async def register(
        self,
        email: str,
        password: str,
        full_name: str,
        roles: Optional[List[str]] = None,
        manager_email: Optional[str] = None,
    ) -> Dict[str, Any]:
        """Создать пользователя."""
        if len(password) < 6:
            raise ValueError("Пароль должен содержать минимум 6 символов")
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
        if len(new_password) < 6:
            raise ValueError("Новый пароль минимум 6 символов")

        user = await self.user_repo.get_by_id(user_id)
        if not user:
            raise ValueError("Пользователь не найден")
        if not verify_password(current_password, user.password_hash):
            raise ValueError("Неверный текущий пароль")

        user.password_hash = hash_password(new_password)

    def _user_to_dict(self, user: User) -> Dict[str, Any]:
        """Преобразовать пользователя в словарь."""
        return {
            "id": str(user.id),
            "email": user.email,
            "full_name": user.full_name,
            "phone": user.phone,
            "manager_email": user.manager_email,
            "is_active": user.is_active,
            "last_login": user.last_login.isoformat() if user.last_login else None,
            "created_at": user.created_at.isoformat() if user.created_at else None,
            "roles": [ur.role for ur in (user.user_roles or [])],
        }
