from typing import Optional, List, Tuple
from sqlalchemy import select, func
from sqlalchemy.orm import selectinload
from sqlalchemy.ext.asyncio import AsyncSession
from uuid import UUID

from .base import BaseRepository
from ..models.user import User, UserRoleEntry


def _default_scope(role_name: str) -> str:
    """Безопасный scope по умолчанию.

    Административный scope присваивается ТОЛЬКО роли 'admin'.
    Для остальных ролей по умолчанию используется наименьший
    привилегированный уровень, чтобы не выдавать лишние права.
    """
    if role_name == "admin":
        return "admin"
    if role_name == "contractor":
        return "organization"
    return "department"


class UserRepository(BaseRepository[User]):
    """Репозиторий для работы с пользователями и ролями."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, User)

    async def get_by_email(self, email: str) -> Optional[User]:
        """Найти пользователя по email с загруженными ролями."""
        from sqlalchemy.orm import selectinload
        stmt = select(User).where(User.email == email).options(selectinload(User.user_roles))
        result = await self.session.execute(stmt)
        return result.scalar_one_or_none()

    async def get_with_roles(self, user_id: UUID) -> Optional[User]:
        """Получить пользователя с ролями."""
        return await self.get_with_relations(user_id, User.user_roles)

    async def list_with_roles(
        self,
        skip: int = 0,
        limit: int = 100,
        filters: Optional[dict] = None,
    ) -> Tuple[List[User], int]:
        """Получить список пользователей с ролями."""
        return await self.list(
            skip=skip,
            limit=limit,
            filters=filters,
            order_by=User.created_at,
            relations=[User.user_roles],
        )

    async def set_roles(self, user_id: UUID, roles: List[str]) -> User:
        """Установить роли пользователю (замена)."""
        user = await self.get_with_roles(user_id)
        if user is None:
            raise ValueError(f"User {user_id} not found")

        # Удаляем старые роли
        user.user_roles = []

        # Создаём новые
        for role_name in roles:
            role_entry = UserRoleEntry(
                user_id=user_id,
                role=role_name,
                scope_level=_default_scope(role_name),
            )
            user.user_roles.append(role_entry)

        await self.session.flush()
        await self.session.refresh(user)
        return user

    async def create_with_roles(
        self,
        email: str,
        password_hash: str,
        full_name: str,
        roles: Optional[List[str]] = None,
        manager_email: Optional[str] = None,
    ) -> User:
        """Создать пользователя с ролями."""
        user = User(
            email=email,
            password_hash=password_hash,
            full_name=full_name,
            manager_email=manager_email,
        )
        self.session.add(user)
        await self.session.flush()

        if roles:
            for role_name in roles:
                role_entry = UserRoleEntry(
                    user_id=user.id,
                    role=role_name,
                    scope_level=_default_scope(role_name),
                )
                self.session.add(role_entry)

        await self.session.flush()
        await self.session.refresh(user)
        return user

    async def email_exists(self, email: str, exclude_user_id: Optional[UUID] = None) -> bool:
        """Проверить, занят ли email (опционально исключая конкретного пользователя)."""
        stmt = select(func.count()).select_from(User).where(User.email == email)
        if exclude_user_id:
            stmt = stmt.where(User.id != exclude_user_id)
        result = await self.session.execute(stmt)
        return result.scalar_one() > 0
