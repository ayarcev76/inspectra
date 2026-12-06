import asyncio
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import text

from src.config import settings

async def setup():
    engine = create_async_engine(settings.DATABASE_URL)
    try:
        async with engine.begin() as conn:
            # Add columns if not exist
            await conn.execute(text("""
                ALTER TABLE inspections ADD COLUMN IF NOT EXISTS score INTEGER
            """))
            await conn.execute(text("""
                ALTER TABLE inspections ADD COLUMN IF NOT EXISTS violations_count INTEGER DEFAULT 0
            """))

            # Get admin user
            result = await conn.execute(
                text("SELECT id FROM users WHERE email = :email"),
                {"email": "admin@inspectra.local"}
            )
            admin_id = result.scalar_one()

            # Create or get enterprise
            result = await conn.execute(
                text("SELECT id FROM enterprises WHERE name = 'Тестовое предприятие'")
            )
            ent = result.scalar_one_or_none()
            if not ent:
                await conn.execute(
                    text("""INSERT INTO enterprises (id, name, is_active, created_at, updated_at)
                            VALUES (gen_random_uuid(), 'Тестовое предприятие', true, now(), now())""")
                )

            # Re-fetch enterprise id
            result = await conn.execute(text("SELECT id FROM enterprises WHERE name = 'Тестовое предприятие'"))
            ent_id = result.scalar_one()

            # Create or get department
            result = await conn.execute(
                text("SELECT id FROM sub_departments WHERE enterprise_id = :eid"),
                {"eid": ent_id}
            )
            dept = result.scalar_one_or_none()
            if dept:
                dept_id = dept
            else:
                await conn.execute(
                    text("""INSERT INTO sub_departments (id, enterprise_id, name, order_index, is_active, created_at, updated_at)
                            VALUES (gen_random_uuid(), :eid, 'Основное подразделение', 1, true, now(), now())"""),
                    {"eid": ent_id}
                )
                result = await conn.execute(
                    text("SELECT id FROM sub_departments WHERE enterprise_id = :eid ORDER BY order_index LIMIT 1"),
                    {"eid": ent_id}
                )
                dept_id = result.scalar_one()

            # Create 3 test inspections
            inspections_data = [
                {
                    "title": "Проверка ремонтных работ",
                    "status": "completed",
                    "types": ["repair"],
                    "score": 87,
                    "violations": 2,
                    "days_ago": 3,
                },
                {
                    "title": "Газоопасные работы - проверка",
                    "status": "in_progress",
                    "types": ["gas_dangerous"],
                    "score": None,
                    "violations": 0,
                    "days_ago": 0,
                    "hours_ago": 2,
                },
                {
                    "title": "Работа на высоте - плановая",
                    "status": "draft",
                    "types": ["work_at_height"],
                    "score": None,
                    "violations": 0,
                    "days_ago": 0,
                },
            ]

            from datetime import datetime, timedelta

            for insp in inspections_data:
                started = datetime.now() - timedelta(days=insp["days_ago"], hours=insp.get("hours_ago", 0))
                completed = started + timedelta(hours=1) if insp["status"] == "completed" else None

                await conn.execute(
                    text("""INSERT INTO inspections (id, enterprise_id, department_id, primary_inspector_id,
                            checklist_types, status, started_at, completed_at, score, violations_count, created_at, updated_at)
                            VALUES (gen_random_uuid(), :eid, :did, :pid, :types, :status, :started, :completed, :score, :violations, now(), now())"""),
                    {
                        "eid": ent_id,
                        "did": dept_id,
                        "pid": admin_id,
                        "types": insp["types"],
                        "status": insp["status"],
                        "started": started,
                        "completed": completed,
                        "title": insp["title"],
                        "score": insp["score"],
                        "violations": insp["violations"],
                    }
                )

            await conn.commit()
            print("SUCCESS! Test data created:")
            print("="*50)
            print("✓ 3 test inspections created")
            print("✓ 1 enterprise: Тестовое предприятие")
            print("✓ 1 department: Основное подразделение")
            print("="*50)
    finally:
        await engine.dispose()

if __name__ == "__main__":
    asyncio.run(setup())
