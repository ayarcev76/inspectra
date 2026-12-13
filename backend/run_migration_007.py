import asyncio
import asyncpg
import os

async def run_migration():
    pg_host = os.getenv('POSTGRES_HOST', 'postgres')
    pg_port = int(os.getenv('POSTGRES_PORT', '5432'))
    pg_db = os.getenv('POSTGRES_DB', 'inspectra')
    pg_user = os.getenv('POSTGRES_USER', 'inspectra')
    pg_pass = os.getenv('POSTGRES_PASSWORD', 'inspectra')
    
    conn = await asyncpg.connect(
        host=pg_host, port=pg_port, database=pg_db, user=pg_user, password=pg_pass
    )
    try:
        with open('/app/migrations/migration_007_inspection_no.sql', 'r') as f:
            sql = f.read()
        await conn.execute(sql)
        print('Migration 007 executed successfully!')
        rows = await conn.fetch('SELECT inspection_no FROM inspections ORDER BY created_at LIMIT 5')
        print('Sample inspection_no values:')
        for row in rows:
            val = row['inspection_no']
            print('  ' + val)
    finally:
        await conn.close()

asyncio.run(run_migration())
