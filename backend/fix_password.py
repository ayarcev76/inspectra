import asyncio
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
from sqlalchemy.orm import sessionmaker
from sqlalchemy import select
from src.models.user import User
from src.core.security import hash_password, verify_password

async def fix():
    engine = create_async_engine('postgresql+asyncpg://inspectra:inspectra_pass@postgres:5432/inspectra')
    async_session = sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    
    async with async_session() as session:
        result = await session.execute(select(User).where(User.email == 'admin@inspectra.ru'))
        admin = result.scalar_one_or_none()
        
        if admin:
            h = hash_password('admin123')
            admin.password_hash = h
            session.add(admin)
            await session.commit()
            print(f'Updated: {admin.email}')
            print(f'Hash: {h}')
            print(f'Verify admin123: {verify_password("admin123", h)}')
        else:
            print('User not found')
    
    await engine.dispose()

asyncio.run(fix())
