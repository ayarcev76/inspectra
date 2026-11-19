import sys
sys.path.insert(0, r'C:\Users\Александр\Inspectra\backend')

from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import text
import asyncio

async def main():
    engine = create_async_engine('postgresql+asyncpg://inspectra:inspectra_pass@localhost:5432/inspectra')
    f = None
    try:
        f = open('C:/tmp/db_check.txt', 'w', encoding='utf-8')
        async with engine.connect() as conn:
            result = await conn.execute(text("SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public'"))
            n = result.scalar()
            f.write('Tables: ' + str(n) + '\n')
            if n > 0:
                await conn.execute(text('DROP SCHEMA public CASCADE'))
                await conn.execute(text('CREATE SCHEMA public'))
                f.write('Dropped\n')
                await conn.commit()
    except Exception as e:
        if f:
            f.write('Error: ' + str(e) + '\n')
    finally:
        if f:
            f.close()
        await engine.dispose()

asyncio.run(main())
