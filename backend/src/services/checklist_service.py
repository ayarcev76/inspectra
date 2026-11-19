from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from uuid import UUID

from ..models.checklist import (
    Checklist, ChecklistSection, ChecklistItem,
    ChecklistNormativeRef, ChecklistItemFlags, ChecklistItemTimeEstimate
)


class ChecklistService:
    """Сервис работы с чек-листами."""

    def __init__(self, db: AsyncSession):
        self.db = db

    async def get_by_id(self, checklist_id: str) -> Checklist | None:
        """Получить чек-лист по ID."""
        return await self.db.get(Checklist, UUID(checklist_id))

    async def list(self, is_active: bool = None, skip: int = 0, limit: int = 100):
        """Список чек-листов."""
        stmt = select(Checklist).order_by(Checklist.name).offset(skip).limit(limit)
        if is_active is not None:
            stmt = stmt.where(Checklist.is_active == is_active)

        result = await self.db.execute(stmt)
        return result.scalars().all()

    async def create(self, name: str, type: str, enterprise_id: str = None) -> Checklist:
        """Создать чек-лист."""
        checklist = Checklist(
            name=name,
            type=type,
            enterprise_id=UUID(enterprise_id) if enterprise_id else None,
        )
        self.db.add(checklist)
        await self.db.flush()
        await self.db.refresh(checklist)
        return checklist

    async def create_section(self, checklist_id: str, name: str, order_index: int, description: str = None) -> ChecklistSection:
        """Добавить раздел в чек-лист."""
        section = ChecklistSection(
            checklist_id=UUID(checklist_id),
            name=name,
            order_index=order_index,
            description=description,
        )
        self.db.add(section)
        await self.db.flush()
        await self.db.refresh(section)
        return section

    async def create_item(
        self,
        section_id: str,
        question: str,
        order_index: int,
        category: str = None,
        normative_refs: list = None,
        flags: dict = None,
        time_estimate: dict = None,
    ) -> ChecklistItem:
        """Добавить пункт в раздел."""
        item = ChecklistItem(
            section_id=UUID(section_id),
            question=question,
            order_index=order_index,
            category=category,
        )
        self.db.add(item)
        await self.db.flush()
        await self.db.refresh(item)

        if normative_refs:
            for ref_data in normative_refs:
                ref = ChecklistNormativeRef(
                    item_id=item.id,
                    normative_doc=ref_data["normative_doc"],
                    normative_clause=ref_data["normative_clause"],
                    normative_text=ref_data.get("normative_text"),
                )
                self.db.add(ref)

        if flags:
            flag_obj = ChecklistItemFlags(
                item_id=item.id,
                stop_work=flags.get("stop_work", False),
                gross_violation=flags.get("gross_violation", False),
                safety_rule=flags.get("safety_rule"),
                photo_required=flags.get("photo_required", False),
            )
            self.db.add(flag_obj)

        if time_estimate:
            te = ChecklistItemTimeEstimate(
                item_id=item.id,
                estimated_seconds=time_estimate.get("estimated_seconds", 15),
                weight=time_estimate.get("weight", 1.0),
            )
            self.db.add(te)

        await self.db.flush()
        await self.db.refresh(item)
        return item

    async def update(self, checklist_id: str, **kwargs) -> Checklist:
        """Обновить чек-лист."""
        checklist = await self.db.get(Checklist, UUID(checklist_id))
        if not checklist:
            raise ValueError("Чек-лист не найден")

        for key, value in kwargs.items():
            if hasattr(checklist, key):
                setattr(checklist, key, value)

        await self.db.flush()
        await self.db.refresh(checklist)
        return checklist

    async def get_items_by_section(self, section_id: str) -> list:
        """Получить все пункты раздела."""
        result = await self.db.execute(
            select(ChecklistItem)
            .where(ChecklistItem.section_id == UUID(section_id))
            .order_by(ChecklistItem.order_index)
        )
        return result.scalars().all()

    async def get_checklist_by_type(self, checklist_type: str) -> Checklist | None:
        """Получить активный чек-лист по типу."""
        result = await self.db.execute(
            select(Checklist)
            .where(Checklist.type == checklist_type, Checklist.is_active == True)
            .order_by(Checklist.version.desc())
            .limit(1)
        )
        return result.scalar_one_or_none()
