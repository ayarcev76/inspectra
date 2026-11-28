from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from uuid import UUID

from ..models.checklist import (
    Checklist, ChecklistSection, ChecklistItem,
    ChecklistNormativeRef, ChecklistItemFlags, ChecklistItemTimeEstimate,
    GlobalSafetyRule,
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
                safety_rule_id=flags.get("safety_rule_id"),
                photo_required_yes=flags.get("photo_required_yes", False),
                photo_required_no=flags.get("photo_required_no", False),
                allow_na=flags.get("allow_na", False),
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

    # === Глобальные правила безопасности ===

    async def get_safety_rule(self, rule_id: str) -> GlobalSafetyRule | None:
        """Получить правило безопасности по ID."""
        return await self.db.get(GlobalSafetyRule, UUID(rule_id))

    async def list_safety_rules(self, is_active: bool = None, skip: int = 0, limit: int = 100):
        """Список правил безопасности."""
        stmt = select(GlobalSafetyRule).order_by(GlobalSafetyRule.order_index, GlobalSafetyRule.name).offset(skip).limit(limit)
        if is_active is not None:
            stmt = stmt.where(GlobalSafetyRule.is_active == is_active)

        result = await self.db.execute(stmt)
        return result.scalars().all()

    async def create_safety_rule(self, name: str, code: str, description: str = None, is_active: bool = True, order_index: int = 0) -> GlobalSafetyRule:
        """Создать правило безопасности."""
        # Проверка уникальности code
        result = await self.db.execute(select(GlobalSafetyRule).where(GlobalSafetyRule.code == code))
        if result.scalar_one_or_none():
            raise ValueError("Правило с таким кодом уже существует")

        rule = GlobalSafetyRule(
            name=name,
            code=code,
            description=description,
            is_active=is_active,
            order_index=order_index,
        )
        self.db.add(rule)
        await self.db.flush()
        await self.db.refresh(rule)
        return rule

    async def update_safety_rule(self, rule_id: str, **kwargs) -> GlobalSafetyRule:
        """Обновить правило безопасности."""
        rule = await self.db.get(GlobalSafetyRule, UUID(rule_id))
        if not rule:
            raise ValueError("Правило безопасности не найдено")

        for key, value in kwargs.items():
            if hasattr(rule, key):
                setattr(rule, key, value)

        await self.db.flush()
        await self.db.refresh(rule)
        return rule

    async def delete_safety_rule(self, rule_id: str):
        """Удалить правило безопасности."""
        rule = await self.db.get(GlobalSafetyRule, UUID(rule_id))
        if rule:
            await self.db.delete(rule)
