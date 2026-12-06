"""ChecklistService — бизнес-логика чек-листов."""

from typing import Optional, List, Dict, Any, Tuple
from uuid import UUID

from ..repositories.checklist_repo import (
    ChecklistRepository, SafetyRuleRepository,
)
from ..models.checklist import Checklist, GlobalSafetyRule


class ChecklistService:
    """Сервис для работы с чек-листами и правилами безопасности."""

    def __init__(self, checklist_repo: ChecklistRepository, safety_rule_repo: SafetyRuleRepository):
        self.checklist_repo = checklist_repo
        self.safety_rule_repo = safety_rule_repo

    # ── CRUD чек-листов ───────────────────────────────────────────

    async def list(
        self,
        skip: int = 0,
        limit: int = 100,
        filters: Optional[Dict[str, Any]] = None,
    ) -> Tuple[List[Checklist], int]:
        """Получить список чек-листов."""
        return await self.checklist_repo.list_with_sections(skip, limit, filters)

    async def get_by_id(self, checklist_id: UUID) -> Optional[Checklist]:
        """Получить чек-лист с секциями."""
        return await self.checklist_repo.get_with_sections(checklist_id)

    async def create(
        self,
        name: str,
        checklist_type: str,
        sections: List[Dict[str, Any]],
    ) -> Checklist:
        """Создать чек-лист с секциями."""
        return await self.checklist_repo.create_with_sections(name, checklist_type, sections)

    async def update(
        self,
        checklist_id: UUID,
        name: Optional[str] = None,
        is_active: Optional[bool] = None,
    ) -> Optional[Checklist]:
        """Обновить чек-лист."""
        updates = {}
        if name is not None:
            updates["name"] = name
        if is_active is not None:
            updates["is_active"] = is_active

        if not updates:
            return await self.get_by_id(checklist_id)

        return await self.checklist_repo.update(checklist_id, **updates)

    async def delete(self, checklist_id: UUID) -> bool:
        """Удалить чек-лист."""
        return await self.checklist_repo.delete(checklist_id)

    async def get_active(self) -> List[Checklist]:
        """Получить все активные чек-листы."""
        return await self.checklist_repo.get_active()

    # ── Правила безопасности ──────────────────────────────────────

    async def list_safety_rules(
        self,
        skip: int = 0,
        limit: int = 100,
        is_active: Optional[bool] = None,
    ) -> Tuple[List[GlobalSafetyRule], int]:
        """Список правил безопасности."""
        filters = {}
        if is_active is not None:
            filters["is_active"] = is_active

        return await self.safety_rule_repo.list(
            skip=skip,
            limit=limit,
            filters=filters,
            order_by=GlobalSafetyRule.order_index,
            order_dir="asc",
        )

    async def get_safety_rule(self, rule_id: UUID) -> Optional[GlobalSafetyRule]:
        """Получить правило безопасности."""
        return await self.safety_rule_repo.get_by_id(rule_id)

    async def create_safety_rule(
        self,
        name: str,
        code: str,
        description: Optional[str] = None,
    ) -> GlobalSafetyRule:
        """Создать правило безопасности."""
        return await self.safety_rule_repo.create(
            name=name,
            code=code,
            description=description,
        )

    async def update_safety_rule(
        self,
        rule_id: UUID,
        name: Optional[str] = None,
        code: Optional[str] = None,
        description: Optional[str] = None,
        is_active: Optional[bool] = None,
        order_index: Optional[int] = None,
    ) -> Optional[GlobalSafetyRule]:
        """Обновить правило безопасности."""
        updates = {}
        if name is not None:
            updates["name"] = name
        if code is not None:
            updates["code"] = code
        if description is not None:
            updates["description"] = description
        if is_active is not None:
            updates["is_active"] = is_active
        if order_index is not None:
            updates["order_index"] = order_index

        return await self.safety_rule_repo.update(rule_id, **updates)

    async def delete_safety_rule(self, rule_id: UUID) -> bool:
        """Удалить правило безопасности."""
        return await self.safety_rule_repo.delete(rule_id)

    async def get_active_safety_rules(self) -> List[GlobalSafetyRule]:
        """Получить активные правила безопасности."""
        return await self.safety_rule_repo.get_active()
