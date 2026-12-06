import asyncio
from sqlalchemy import text
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession

DATABASE_URL = "postgresql+asyncpg://inspectra:inspectra_pass@postgres:5432/inspectra"

async def save_hash():
    engine = create_async_engine(DATABASE_URL)
    async with engine.connect() as conn:
        result = await conn.execute(text("SELECT password_hash FROM users WHERE email = 'admin@inspectra.ru'"))
        h = result.scalar()
        with open('/tmp/hash.txt', 'w') as f:
            f.write(h)
        print("Saved to /tmp/hash.txt")
    await engine.dispose()

if __name__ == "__main__":
    asyncio.run(save_hash())
