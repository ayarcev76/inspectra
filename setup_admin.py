import asyncio, asyncpg

async def setup():
    conn = await asyncpg.connect(
        host='localhost',
        port=5432,
        user='inspectra',
        password='inspectra_pass',
        database='inspectra'
    )
    
    # Check admin roles
    result = await conn.fetch(
        "SELECT u.email, ur.role FROM users u JOIN user_roles ur ON ur.user_id = u.id WHERE u.email = 'admin@inspectra.local'"
    )
    print("Admin roles:", result)
    
    # Check if admin has password_hash set
    result2 = await conn.fetch("SELECT email, password_hash IS NOT NULL as has_pw FROM users WHERE email = 'admin@inspectra.local'")
    print("Admin pw:", result2)
    
    await conn.close()

asyncio.run(setup())
