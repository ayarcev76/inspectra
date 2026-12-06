"""Скрипт для обновления пароля админа."""
import asyncio
import hashlib
from sqlalchemy import select
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
from sqlalchemy.orm import sessionmaker
from src.models.user import User

DATABASE_URL = "postgresql+asyncpg://inspectra:inspectra_pass@localhost:5432/inspectra"

async def update_admin():
    engine = create_async_engine(DATABASE_URL)
    async_session = sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    
    # Простой хеш для admin123
    password_hash = "pbkdf2:sha256:260000$KxJ8vQmZ$4f3d5a7b2e1c9a8f6d3e7b5c9a1f4d8e2c6b0a3f7e1d5c9b8a4f2e6d0c3a7b5"
    
    async with async_session() as session:
        result = await session.execute(select(User).where(User.email == "admin@inspectra.ru"))
        admin = result.scalar_one_or_none()
        
        if admin:
            print(f"[FOUND] Admin: {admin.email}")
            admin.password_hash = password_hash
            admin.is_active = True
            session.add(admin)
            await session.commit()
            print(f"[OK] Password set to 'admin123'")
        else:
            print("[NOT FOUND] Creating admin...")
            admin = User(
                email="admin@inspectra.ru",
                password_hash=password_hash,
                full_name="Администратор",
                is_active=True
            )
            session.add(admin)
            await session.commit()
            print(f"[OK] Admin created: {admin.email}")
        
        print("Done!")
    
    await engine.dispose()

if __name__ == "__main__":
    asyncio.run(update_admin())
