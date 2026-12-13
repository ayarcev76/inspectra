import asyncio
from sqlalchemy.ext.asyncio import create_async_session, async_sessionmaker
from sqlalchemy.orm import selectinload
from sqlalchemy import text

from src.models.inspection import Inspection, InspectionChecklist
from src.core.dependencies import engine

async def check():
    async with async_sessionmaker(engine)() as session:
        # Raw SQL count
        result = await session.execute(text("SELECT COUNT(*) FROM inspections"))
        print('DB Count:', result.scalar_one())
        
        # Query inspections
        from sqlalchemy import select
        stmt = (
            select(Inspection)
            .options(
                selectinload(Inspection.checklists)
                .selectinload(InspectionChecklist.answers),
            )
        )
        result = await session.execute(stmt)
        inspections = result.scalars().all()
        print(f'ORM Count: {len(inspections)}')
        
        for insp in inspections[:3]:
            print(f'  Inspection: id={insp.id}, status={insp.status}, score={insp.score}, violations_count={insp.violations_count}')
            print(f'    checklists: {len(insp.checklists)}')
            for ic in insp.checklists:
                print(f'      checklist: type={ic.checklist_type_code}, status={ic.status}, answers={len(ic.answers)}')

asyncio.run(check())
