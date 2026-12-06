"""Скрипт для применения миграции 004."""
import asyncio
import os
from pathlib import Path

# Read the SQL migration
migration_path = Path(__file__).parent / "migration_004.sql"
sql = migration_path.read_text(encoding="utf-8")

async def run_migration():
    import asyncpg

    database_url = os.getenv(
        "DATABASE_URL",
        "postgresql://inspectra:inspectra_pass@localhost:5432/inspectra"
    )

    print(f"[MIGRATE] Applying migration_004.sql...")

    conn = await asyncpg.connect(database_url)
    try:
        # Split SQL by semicolons and execute each statement
        statements = [s.strip() for s in sql.split(';') if s.strip()]
        for i, stmt in enumerate(statements):
            if stmt:
                # Print first 80 chars for visibility
                preview = stmt[:80].replace('\n', ' ')
                await conn.execute(stmt)
                print(f"  [{i+1}] OK — {preview}...")

        print("[OK] Migration applied successfully")
    except Exception as e:
        print(f"[ERROR] Migration failed: {e}")
        raise
    finally:
        await conn.close()


if __name__ == "__main__":
    asyncio.run(run_migration())
