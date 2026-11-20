"""
Скрипт для создания начального администратора в системе Inspectra.

Использование:
    python create_initial_admin.py

Переменные окружения (.env):
    DATABASE_URL=postgresql+asyncpg://inspectra:inspectra_pass@localhost:5432/inspectra
"""
import asyncio
import sys
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from src.config import settings
from src.core.dependencies import async_session_factory
from src.core.security import hash_password
from src.models.user import User, UserRoleEntry
from src.core.constants import UserRole


async def create_initial_admin():
    """Создаёт начального администратора, если его ещё нет."""
    async with async_session_factory() as db:
        # Проверяем, есть ли уже администратор
        result = await db.execute(
            select(User).where(User.email == "admin@inspectra.ru")
        )
        admin = result.scalar_one_or_none()

        if admin:
            print("[OK] Администратор admin@inspectra.ru уже существует.")
            return

        # Создаём администратора
        admin = User(
            email="admin@inspectra.ru",
            password_hash=hash_password("admin_pass_123"),
            full_name="Администратор Системы",
            is_active=True,
        )
        db.add(admin)
        await db.flush()

        # Назначаем роль admin
        admin_role = UserRoleEntry(
            user_id=admin.id,
            role=UserRole.ADMIN,
        )
        db.add(admin_role)

        await db.commit()
        print("[OK] Администратор создан:")
        print(f"   Email:    admin@inspectra.ru")
        print(f"   Пароль:   admin_pass_123")
        print(f"   Роль:     admin")
        print(f"\n[WARN] Обязательно измените пароль после первого входа!")


if __name__ == "__main__":
    try:
        asyncio.run(create_initial_admin())
    except Exception as e:
        print(f"❌ Ошибка: {e}", file=sys.stderr)
        sys.exit(1)
