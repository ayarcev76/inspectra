import asyncio, bcrypt
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import text

async def main():
    e = create_async_engine("postgresql+asyncpg://inspectra:inspectra_pass@postgres:5432/inspectra")
    async with e.begin() as c:
        h = bcrypt.hashpw(b"password", bcrypt.gensalt(rounds=12)).decode()
        await c.execute(text("UPDATE users SET password_hash=:h WHERE email=:e"), {"h": h, "e": "admin@inspectra.ru"})
        print("Updated:", h[:30], "...")
    await e.dispose()

asyncio.run(main())
