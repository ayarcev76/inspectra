from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from typing import Optional, List, Tuple, Any
from uuid import UUID

from ..models.checklist import Checklist, ChecklistSection, ChecklistItem


class ChecklistRepository:
    """Репозиторий для работы с чек-листами."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def get_by_id(self, id: str) -> Optional[Checklist]:
        return await self.session.get(Checklist, UUID(id))

    async def get_by_type(self, checklist_type: str) -> Optional[Checklist]:
        result = await self.session.execute(
            select(Checklist)
            .where(Checklist.type == checklist_type, Checklist.is_active == True)
            .order_by(Checklist.version.desc())
            .limit(1)
        )
        return result.scalar_one_or_none()

    async def list(self, skip: int = 0, limit: int = 100, is_active: bool = None) -> Tuple[List[Checklist], int]:
        stmt = select(Checklist).order_by(Checklist.name)
        count_stmt = select(func.count()).select_from(Checklist)

        if is_active is not None:
            stmt = stmt.where(Checklist.is_active == is_active)
            count_stmt = count_stmt.where(Checklist.is_active == is_active)

        count_result = await self.session.execute(count_stmt)
        total = count_result.scalar_one()

        stmt = stmt.offset(skip).limit(limit)
        result = await self.session.execute(stmt)
        items = result.scalars().all()
        return list(items), total

    async def create(self, name: str, type: str, enterprise_id: str = None) -> Checklist:
        checklist = Checklist(
            name=name,
            type=type,
            enterprise_id=UUID(enterprise_id) if enterprise_id else None,
        )
        self.session.add(checklist)
        await self.session.flush()
        await self.session.refresh(checklist)
        return checklist

    async def update(self, id: str, **kwargs) -> Checklist:
        checklist = await self.get_by_id(id)
        if not checklist:
            raise ValueError("Чек-лист не найден")

        for key, value in kwargs.items():
            if hasattr(checklist, key):
                setattr(checklist, key, value)

        await self.session.flush()
        await self.session.refresh(checklist)
        return checklist

    async def delete(self, id: str):
        checklist = await self.get_by_id(id)
        if checklist:
            await self.session.delete(checklist)

    async def get_sections(self, checklist_id: str) -> List[ChecklistSection]:
        result = await self.session.execute(
            select(ChecklistSection)
            .where(ChecklistSection.checklist_id == UUID(checklist_id))
            .order_by(ChecklistSection.order_index)
        )
        return result.scalars().all()

    async def get_items(self, section_id: str) -> List[ChecklistItem]:
        result = await self.session.execute(
            select(ChecklistItem)
            .where(ChecklistItem.section_id == UUID(section_id))
            .order_by(ChecklistItem.order_index)
        )
        return result.scalars().all()
