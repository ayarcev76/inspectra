import asyncio
from sqlalchemy import select
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
from sqlalchemy.orm import sessionmaker
from src.models.user import User
from src.core.security import verify_password

DATABASE_URL = "postgresql+asyncpg://inspectra:inspectra_pass@postgres:5432/inspectra"

async def test_login():
    engine = create_async_engine(DATABASE_URL)
    async_session = sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    
    async with async_session() as session:
        result = await session.execute(select(User).where(User.email == "admin@inspectra.ru"))
        user = result.scalar_one_or_none()
        
        if user:
            print(f"[FOUND] User: {user.email}")
            print(f"[HASH] {user.password_hash[:30]}...")
            
            # Тестируем verify_password
            result = verify_password("admin", user.password_hash)
            print(f"[VERIFY] 'admin' -> {result}")
            
            result2 = verify_password("test", user.password_hash)
            print(f"[VERIFY] 'test' -> {result2}")
        else:
            print("[NOT FOUND] Admin")
    
    await engine.dispose()

if __name__ == "__main__":
    asyncio.run(test_login())
