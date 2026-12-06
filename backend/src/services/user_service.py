"""UserService — админ-логика управления пользователями."""

from typing import Optional, List, Dict, Any, Tuple
from uuid import UUID

from ..core.security import hash_password
from ..repositories.user_repo import UserRepository


class UserService:
    """Сервис для административного управления пользователями."""

    def __init__(self, user_repo: UserRepository):
        self.user_repo = user_repo

    async def list(
        self,
        skip: int = 0,
        limit: int = 100,
        role_filter: Optional[str] = None,
    ) -> Tuple[List[Dict[str, Any]], int]:
        """Список пользователей."""
        filters = {}
        if role_filter:
            # Фильтр по роли — нужно искать через UserRoleEntry
            # Для простоты пока без фильтрации по роли на уровне репозитория
            pass

        users, total = await self.user_repo.list_with_roles(skip, limit, filters)
        return [self._user_to_dict(u) for u in users], total

    async def get_by_id(self, user_id: UUID) -> Optional[Dict[str, Any]]:
        """Получить пользователя по ID."""
        user = await self.user_repo.get_with_roles(user_id)
        return self._user_to_dict(user) if user else None

    async def create(
        self,
        email: str,
        password: str,
        full_name: str,
        roles: Optional[List[str]] = None,
        manager_email: Optional[str] = None,
    ) -> Dict[str, Any]:
        """Создать пользователя."""
        if await self.user_repo.email_exists(email):
            raise ValueError("Пользователь с таким email уже существует")
        if len(password) < 6:
            raise ValueError("Пароль должен содержать минимум 6 символов")

        user = await self.user_repo.create_with_roles(
            email=email,
            password_hash=hash_password(password),
            full_name=full_name,
            roles=roles or [],
            manager_email=manager_email,
        )
        return self._user_to_dict(user)

    async def update(
        self,
        user_id: UUID,
        full_name: Optional[str] = None,
        email: Optional[str] = None,
        roles: Optional[List[str]] = None,
    ) -> Dict[str, Any]:
        """Обновить пользователя."""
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

        # Обновление ролей
        if roles is not None:
            await self.user_repo.set_roles(user_id, roles)

        # Перезагружаем с ролями
        updated = await self.user_repo.get_with_roles(user_id)
        return self._user_to_dict(updated)

    async def delete(self, user_id: UUID) -> bool:
        """Удалить пользователя."""
        return await self.user_repo.delete(user_id)

    def _user_to_dict(self, user) -> Dict[str, Any]:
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
            "user_roles": [
                {
                    "id": str(r.id),
                    "role": r.role,
                    "enterprise_id": str(r.enterprise_id) if r.enterprise_id else None,
                }
                for r in (user.user_roles or [])
            ],
        }
