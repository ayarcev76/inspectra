"""Создаёт тестового админа с bcrypt-паролем прямо в PostgreSQL."""
import asyncio
import subprocess
import sys

ADMIN_EMAIL = "admin@inspectra.ru"
ADMIN_PASSWORD = "admin123"
ADMIN_FULL_NAME = "Администратор"

def hash_bcrypt(password: str) -> str:
    import bcrypt
    return bcrypt.hashpw(password.encode(), bcrypt.gensalt()).decode()

def main():
    hashed = hash_bcrypt(ADMIN_PASSWORD)
    print(f"Hashed password with bcrypt: {hashed[:30]}...")

    sql = f"""
    INSERT INTO users (id, email, password_hash, full_name, is_active, created_at, updated_at)
    VALUES (gen_random_uuid(), '{ADMIN_EMAIL}', '{hashed}', '{ADMIN_FULL_NAME}', TRUE, NOW(), NOW())
    ON CONFLICT (email) DO UPDATE
    SET password_hash = '{hashed}', full_name = '{ADMIN_FULL_NAME}', updated_at = NOW()
    RETURNING id;
    """

    result = subprocess.run(
        ["docker", "exec", "inspectra-postgres-1", "psql", "-U", "inspectra", "-d", "inspectra", "-t", "-A", "-c", sql],
        capture_output=True, text=True
    )

    if result.returncode != 0:
        print(f"ERROR: {result.stderr}")
        sys.exit(1)

    user_id = result.stdout.strip()
    print(f"User created/updated: {user_id}")

    # Check if admin role exists
    check_role = f"""
    INSERT INTO user_roles (id, user_id, role)
    VALUES (gen_random_uuid(), '{user_id}', 'admin')
    ON CONFLICT DO NOTHING;
    """
    result2 = subprocess.run(
        ["docker", "exec", "inspectra-postgres-1", "psql", "-U", "inspectra", "-d", "inspectra", "-t", "-A", "-c", check_role],
        capture_output=True, text=True
    )

    print(f"\n✅ Админ создан: {ADMIN_EMAIL} / {ADMIN_PASSWORD}")
    print("Можно логиниться через /api/v1/auth/login")

if __name__ == "__main__":
    main()
