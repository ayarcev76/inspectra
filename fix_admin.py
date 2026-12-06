import asyncio, asyncpg
from hashlib import sha256

async def fix():
    conn = await asyncpg.connect(
        host='localhost',
        port=5432,
        user='inspectra',
        password='inspectra_pass',
        database='inspectra'
    )
    
    existing = await conn.fetchval("SELECT id FROM users WHERE email = 'admin@inspectra.ru'")
    print("Existing admin@inspectra.ru:", existing)
    
    if not existing:
        pw = sha256('password'.encode()).hexdigest()
        await conn.execute(
            "INSERT INTO users (id, email, password_hash, full_name, is_active) VALUES (gen_random_uuid(), 'admin@inspectra.ru', $1, 'Администратор Системы', TRUE)",
            pw
        )
        print("Created user")
        user_id = await conn.fetchval("SELECT id FROM users WHERE email = 'admin@inspectra.ru'")
        
        role_exists = await conn.fetchval("SELECT 1 FROM user_roles WHERE user_id = $1", user_id)
        if not role_exists:
            await conn.execute(
                "INSERT INTO user_roles (id, user_id, role) VALUES (gen_random_uuid(), $1, 'admin')",
                user_id
            )
            print("Created admin role")
    else:
        pw = sha256('password'.encode()).hexdigest()
        await conn.execute("UPDATE users SET password_hash = $1 WHERE email = 'admin@inspectra.ru'", pw)
        print("Updated password")
    
    result = await conn.fetch(
        "SELECT u.email, u.full_name, ur.role FROM users u JOIN user_roles ur ON ur.user_id = u.id WHERE u.email = 'admin@inspectra.ru'"
    )
    print("Final:", result)
    
    await conn.close()

asyncio.run(fix())
