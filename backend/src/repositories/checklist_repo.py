from typing import Optional, List, Tuple
from sqlalchemy import select
from sqlalchemy.orm import selectinload
from sqlalchemy.ext.asyncio import AsyncSession
from uuid import UUID

from .base import BaseRepository
from ..models.checklist import (
    Checklist, ChecklistSection, ChecklistItem,
    ChecklistItemFlags, ChecklistNormativeRef, GlobalSafetyRule,
)


class ChecklistRepository(BaseRepository[Checklist]):
    """Репозиторий для чек-листов."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, Checklist)

    async def get_with_sections(
        self, checklist_id: UUID
    ) -> Optional[Checklist]:
        """Получить чек-лист с секциями и элементами."""
        return await self.get_with_relations(
            checklist_id,
            Checklist.sections,
        )

    async def list_with_sections(
        self,
        skip: int = 0,
        limit: int = 100,
        filters: Optional[dict] = None,
    ) -> Tuple[List[Checklist], int]:
        """Список чек-листов с секциями."""
        return await self.list(
            skip=skip,
            limit=limit,
            filters=filters,
            order_by=Checklist.created_at,
            relations=[Checklist.sections],
        )

    async def create_with_sections(
        self,
        name: str,
        checklist_type: str,
        sections: List[dict],
    ) -> Checklist:
        """Создать чек-лист с секциями и элементами."""
        checklist = Checklist(name=name, checklist_type=checklist_type)
        self.session.add(checklist)
        await self.session.flush()

        for section_data in sections:
            section = ChecklistSection(
                checklist_id=checklist.id,
                name=section_data["name"],
                order_index=section_data.get("order_index", 0),
            )
            self.session.add(section)
            await self.session.flush()

            for item_data in section_data.get("items", []):
                item = ChecklistItem(
                    section_id=section.id,
                    question=item_data["question"],
                    order_index=item_data.get("order_index", 0),
                )
                self.session.add(item)
                await self.session.flush()

        await self.session.flush()
        await self.session.refresh(checklist)
        return checklist

    async def get_by_type(self, checklist_type: str) -> Optional[Checklist]:
        """Найти чек-лист по типу."""
        return await self.get_by_fields(checklist_type=checklist_type)

    async def get_active(self) -> List[Checklist]:
        """Получить все активные чек-листы."""
        result = await self.session.execute(
            select(Checklist)
            .where(Checklist.is_active == True)
            .order_by(Checklist.name)
        )
        return result.scalars().all()


class SectionRepository(BaseRepository[ChecklistSection]):
    """Репозиторий для секций чек-листа."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, ChecklistSection)

    async def get_with_items(self, section_id: UUID) -> Optional[ChecklistSection]:
        """Получить секцию с элементами."""
        return await self.get_with_relations(section_id, ChecklistSection.items)


class ItemRepository(BaseRepository[ChecklistItem]):
    """Репозиторий для элементов чек-листа."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, ChecklistItem)

    async def get_with_flags(self, item_id: UUID) -> Optional[ChecklistItem]:
        """Получить элемент с флагами."""
        return await self.get_with_relations(item_id, ChecklistItem.flags)


class NormativeRefRepository(BaseRepository[ChecklistNormativeRef]):
    """Репозиторий для нормативных ссылок."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, ChecklistNormativeRef)


class SafetyRuleRepository(BaseRepository[GlobalSafetyRule]):
    """Репозиторий для правил безопасности."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, GlobalSafetyRule)

    async def get_active(self) -> List[GlobalSafetyRule]:
        """Получить активные правила."""
        result = await self.session.execute(
            select(GlobalSafetyRule)
            .where(GlobalSafetyRule.is_active == True)
            .order_by(GlobalSafetyRule.order_index)
        )
        return result.scalars().all()
