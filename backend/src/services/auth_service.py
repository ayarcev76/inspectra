from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from uuid import UUID

from ..models.user import User, UserRoleEntry


class AuthService:
    """Сервис авторизации и управления пользователями."""

    def __init__(self, db: AsyncSession):
        self.db = db

    async def authenticate(self, email: str, password: str) -> dict | None:
        """Аутентификация пользователя."""
        from ..core.security import verify_password, create_access_token, create_refresh_token

        result = await self.db.execute(select(User).where(User.email == email))
        user = result.scalar_one_or_none()

        if not user or not verify_password(password, user.password_hash):
            return None

        if not user.is_active:
            return None

        roles_result = await self.db.execute(
            select(UserRoleEntry).where(UserRoleEntry.user_id == user.id)
        )
        roles = roles_result.scalars().all()
        primary_role = roles[0].role if roles else "inspector"

        return {
            "user": {
                "id": str(user.id),
                "email": user.email,
                "full_name": user.full_name,
            },
            "access_token": create_access_token({"sub": str(user.id), "role": primary_role}),
            "refresh_token": create_refresh_token({"sub": str(user.id)}),
        }

    async def create_user(self, email: str, password: str, full_name: str, manager_email: str = None) -> User:
        """Создание нового пользователя."""
        from ..core.security import hash_password

        # Проверяем уникальность email
        result = await self.db.execute(select(User).where(User.email == email))
        if result.scalar_one_or_none():
            raise ValueError(f"Пользователь с email {email} уже существует")

        user = User(
            email=email,
            password_hash=hash_password(password),
            full_name=full_name,
            manager_email=manager_email,
        )
        self.db.add(user)
        await self.db.flush()
        await self.db.refresh(user)
        return user

    async def assign_role(self, user_id: str, role: str, enterprise_id: str = None) -> UserRoleEntry:
        """Назначение роли пользователю."""
        role_entry = UserRoleEntry(
            user_id=UUID(user_id),
            role=role,
            enterprise_id=UUID(enterprise_id) if enterprise_id else None,
        )
        self.db.add(role_entry)
        await self.db.flush()
        await self.db.refresh(role_entry)
        return role_entry
