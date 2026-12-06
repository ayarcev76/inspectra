import asyncio
from sqlalchemy import text
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
from sqlalchemy.orm import sessionmaker

DATABASE_URL = "postgresql+asyncpg://inspectra:inspectra_pass@postgres:5432/inspectra"

async def get_hash():
    engine = create_async_engine(DATABASE_URL)
    async with engine.connect() as conn:
        result = await conn.execute(text("SELECT password_hash FROM users WHERE email = 'admin@inspectra.ru'"))
        h = result.scalar()
        print(f"HASH: {h}")
        print(f"LENGTH: {len(h)}")
    await engine.dispose()

if __name__ == "__main__":
    asyncio.run(get_hash())
