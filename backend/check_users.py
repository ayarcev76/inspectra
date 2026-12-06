import asyncio
from sqlalchemy import select
from src.core.database import async_engine
from src.models import User, UserRoleEntry

async def check():
    async with async_engine.begin() as conn:
        result = await conn.execute(select(User))
        users = result.all()
        print('Users:')
        for u in users:
            print(f'  {u.email} | {u.full_name}')
        result = await conn.execute(select(UserRoleEntry))
        roles = result.all()
        print('Roles:')
        for r in roles:
            print(f'  {r.user_id} -> {r.role}')

asyncio.run(check())
