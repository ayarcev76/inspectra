import asyncio, asyncpg
from hashlib import sha256

async def reset():
    conn = await asyncpg.connect(
        host='localhost',
        port=5432,
        user='inspectra',
        password='inspectra_pass',
        database='inspectra'
    )
    pw_hash = sha256('admin_pass_123'.encode()).hexdigest()
    admin_id = await conn.fetchval("SELECT id FROM users WHERE email = 'admin@inspectra.local'")
    print("Admin ID:", admin_id)
    await conn.execute("UPDATE users SET password_hash = $1 WHERE email = 'admin@inspectra.local'", pw_hash)
    await conn.close()
    print("Password reset OK")

asyncio.run(reset())
