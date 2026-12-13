import asyncio
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import text

async def check():
    async with create_async_engine("postgresql+asyncpg://inspectra:inspectra123@localhost:5432/inspectra").begin() as conn:
        result = await conn.execute(text("SELECT COUNT(*) FROM inspections"))
        print('Count:', result.scalar_one())
        result2 = await conn.execute(text("SELECT id, status, work_order_no, created_at FROM inspections LIMIT 5"))
        for row in result2:
            print('Row:', row)

asyncio.run(check())
