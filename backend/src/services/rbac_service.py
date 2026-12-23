from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from uuid import UUID

from ..models.user import User, UserRoleEntry
from ..core.constants import UserRole


class RBACService:
    """Сервис проверки ролей и прав доступа."""

    def __init__(self, db: AsyncSession):
        self.db = db

    async def get_user_roles(self, user_id: str) -> list[str]:
        """Получить все роли пользователя."""
        result = await self.db.execute(
            select(UserRoleEntry).where(UserRoleEntry.user_id == UUID(user_id))
        )
        entries = result.scalars().all()
        return [e.role for e in entries]

    async def get_user_enterprises(self, user_id: str) -> list:
        """Получить предприятия, к которым привязан пользователь."""
        result = await self.db.execute(
            select(UserRoleEntry).where(UserRoleEntry.user_id == UUID(user_id))
        )
        entries = result.scalars().all()
        return [e.enterprise_id for e in entries if e.enterprise_id]

    async def has_role(self, user_id: str, required_role: str) -> bool:
        """Проверить, есть ли у пользователя необходимая роль."""
        roles = await self.get_user_roles(user_id)
        return required_role in roles or UserRole.ADMIN.value in roles

    async def has_enterprise_access(self, user_id: str, enterprise_id: str) -> bool:
        """Проверить доступ к предприятию."""
        result = await self.db.execute(
            select(UserRoleEntry).where(
                UserRoleEntry.user_id == UUID(user_id),
                UserRoleEntry.enterprise_id == UUID(enterprise_id),
            )
        )
        return result.scalar_one_or_none() is not None

    async def check_admin(self, user_id: str) -> bool:
        """Проверить, является ли пользователь администратором."""
        return await self.has_role(user_id, UserRole.ADMIN.value)

    async def check_manager(self, user_id: str) -> bool:
        """Проверить, является ли пользователь руководителем."""
        return await self.has_role(user_id, UserRole.MANAGER.value)

    async def check_contractor(self, user_id: str) -> bool:
        """Проверить, является ли пользователь представителем подрядчика."""
        return await self.has_role(user_id, UserRole.CONTRACTOR.value)

    async def check_inspector(self, user_id: str) -> bool:
        """Проверить, является ли пользователь инспектором."""
        roles = await self.get_user_roles(user_id)
        return UserRole.INSPECTOR.value in roles or UserRole.ADMIN.value in roles

    async def filter_by_enterprise(self, user_id: str, query, enterprise_id: str = None):
        """
        Отфильтровать запрос по предприятию пользователя.
        Если enterprise_id не указан — берётся первое доступное.
        """
        if enterprise_id:
            return query.where(query.clause_element.froms[0].c.enterprise_id == UUID(enterprise_id))

        enterprises = await self.get_user_enterprises(user_id)
        if not enterprises:
            # Глобальная роль — доступен ко всему
            return query

        return query.where(query.clause_element.froms[0].c.enterprise_id.in_(enterprises))
