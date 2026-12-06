import asyncio, asyncpg
from hashlib import sha256

async def debug():
    conn = await asyncpg.connect(
        host='localhost',
        port=5432,
        user='inspectra',
        password='inspectra_pass',
        database='inspectra'
    )
    
    # Check if user exists
    user = await conn.fetchrow("SELECT id, email, password_hash, full_name FROM users WHERE email = 'admin@inspectra.ru'")
    if user:
        print("User found:")
        print(f"  ID: {user['id']}")
        print(f"  Email: {user['email']}")
        print(f"  Password hash: {user['password_hash'][:20]}...")
        print(f"  Hash length: {len(user['password_hash'])}")
        
        # Verify hash matches 'password'
        expected = sha256('password'.encode()).hexdigest()
        print(f"  Expected hash: {expected[:20]}...")
        print(f"  Hash matches: {user['password_hash'] == expected}")
    else:
        print("User NOT FOUND!")
    
    # Check roles
    roles = await conn.fetch(
        "SELECT ur.role, u.email FROM user_roles ur JOIN users u ON u.id = ur.user_id WHERE u.email = 'admin@inspectra.ru'"
    )
    print(f"  Roles: {roles}")
    
    await conn.close()

asyncio.run(debug())
