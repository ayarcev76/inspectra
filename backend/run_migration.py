"""Асинхронный скрипт для применения миграций alembic."""
import asyncio
import sys
import os
from pathlib import Path

# Add backend to path
backend_dir = Path(__file__).parent
sys.path.insert(0, str(backend_dir))

from sqlalchemy.ext.asyncio import create_async_engine, async_sessionmaker
from sqlalchemy import text
from alembic.config import Config
from alembic import command


async def run_migrations():
    """Run alembic migrations asynchronously."""
    # Read DATABASE_URL from environment or use default
    database_url = os.getenv(
        "DATABASE_URL",
        "postgresql+asyncpg://inspectra:inspectra_pass@localhost:5432/inspectra"
    )
    
    print("[CONFIG] Connecting to database...")
    print(f"   URL: {database_url.split('@')[-1] if '@' in database_url else 'unknown'}")
    
    # Create async engine
    engine = create_async_engine(database_url, echo=False)
    
    try:
        # Test connection
        async with engine.connect() as conn:
            await conn.execute(text("SELECT 1"))
            print("[OK] Connection established")
        
        # Get alembic config
        alembic_cfg = Config(backend_dir / "alembic.ini")
        
        # Run migrations
        print("\n[MIGRATE] Applying migrations...")
        command.upgrade(alembic_cfg, "head")
        print("[OK] Migrations applied successfully")
        
        # Show current version
        async with engine.connect() as conn:
            result = await conn.execute(text(
                "SELECT version_num FROM alembic_version ORDER BY version_num DESC LIMIT 1"
            ))
            version = result.scalar_one()
            print(f"   Current version: {version}")
            
    except Exception as e:
        print(f"[ERROR] Migration failed: {e}", file=sys.stderr)
        sys.exit(1)
    finally:
        await engine.dispose()


if __name__ == "__main__":
    asyncio.run(run_migrations())
