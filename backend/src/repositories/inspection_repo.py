from typing import Optional, List, Tuple
from datetime import datetime
from sqlalchemy import select, func
from sqlalchemy.orm import selectinload
from sqlalchemy.ext.asyncio import AsyncSession
from uuid import UUID

from .base import BaseRepository
from ..models.inspection import (
    Inspection, InspectionChecklist, InspectionItemAnswer,
    InspectionPhoto, InspectionAssignment, MonthlyPlan, MonthlyPlanItem,
    Enterprise, SubDepartment,
)
from ..core.constants import InspectionStatus


class InspectionRepository(BaseRepository[Inspection]):
    """Репозиторий для инспекций."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, Inspection)

    async def get_with_checklists(
        self, inspection_id: UUID
    ) -> Optional[Inspection]:
        """Получить инспекцию с чек-листами."""
        return await self.get_with_relations(
            inspection_id,
            Inspection.checklists,
        )

    async def list_with_checklists(
        self,
        skip: int = 0,
        limit: int = 100,
        filters: Optional[dict] = None,
    ) -> Tuple[List[Inspection], int]:
        """Список инспекций с чек-листами."""
        return await self.list(
            skip=skip,
            limit=limit,
            filters=filters,
            order_by=Inspection.created_at,
            relations=[Inspection.checklists],
        )

    async def get_by_status(
        self,
        status: InspectionStatus,
        skip: int = 0,
        limit: int = 100,
    ) -> Tuple[List[Inspection], int]:
        """Получить инспекции по статусу."""
        return await self.list(
            skip=skip,
            limit=limit,
            filters={"status": status.value},
            order_by=Inspection.created_at,
            order_dir="desc",
            relations=[Inspection.checklists],
        )

    async def get_by_inspector(
        self,
        inspector_id: UUID,
        status: Optional[InspectionStatus] = None,
        skip: int = 0,
        limit: int = 100,
    ) -> Tuple[List[Inspection], int]:
        """Получить инспекции конкретного инспектора."""
        filters = {"primary_inspector_id": inspector_id}
        if status:
            filters["status"] = status.value
        return await self.list(
            skip=skip,
            limit=limit,
            filters=filters,
            order_by=Inspection.created_at,
            order_dir="desc",
            relations=[Inspection.checklists],
        )

    async def get_in_progress(self, inspector_id: UUID) -> Optional[Inspection]:
        """Получить текущую активную инспекцию инспектора."""
        result = await self.session.execute(
            select(Inspection)
            .where(
                Inspection.primary_inspector_id == inspector_id,
                Inspection.status == InspectionStatus.IN_PROGRESS.value,
            )
            .order_by(Inspection.created_at.desc())
        )
        return result.scalar_one_or_none()

    async def get_answers_by_checklist(
        self, inspection_checklist_id: UUID
    ) -> List[InspectionItemAnswer]:
        """Получить все ответы для чек-листа инспекции."""
        result = await self.session.execute(
            select(InspectionItemAnswer)
            .where(InspectionItemAnswer.inspection_checklist_id == inspection_checklist_id)
            .order_by(InspectionItemAnswer.checklist_item_id)
        )
        return result.scalars().all()

    async def get_violations_count(
        self, inspection_id: UUID
    ) -> int:
        """Подсчитать количество нарушений."""
        result = await self.session.execute(
            select(func.count())
            .select_from(InspectionItemAnswer)
            .join(InspectionChecklist, InspectionItemAnswer.inspection_checklist_id == InspectionChecklist.id)
            .where(
                InspectionChecklist.inspection_id == inspection_id,
                InspectionItemAnswer.status == "fail",
            )
        )
        return result.scalar_one()

    async def get_dashboard_stats(self) -> dict:
        """Статистика для дашборда."""
        total = await self.count()
        in_progress = await self.count({"status": InspectionStatus.IN_PROGRESS.value})
        completed = await self.count({"status": InspectionStatus.COMPLETED.value})
        draft = await self.count({"status": InspectionStatus.DRAFT.value})

        # За последнюю неделю
        week_ago = datetime.utcnow().isoformat()
        recent_stmt = select(func.count()).select_from(Inspection).where(
            Inspection.created_at >= week_ago
        )
        recent_result = await self.session.execute(recent_stmt)
        this_week = recent_result.scalar_one()

        return {
            "total": total,
            "in_progress": in_progress,
            "completed": completed,
            "draft": draft,
            "this_week": this_week,
        }


class InspectionChecklistRepository(BaseRepository[InspectionChecklist]):
    """Репозиторий для чек-листов инспекции."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, InspectionChecklist)


class InspectionAnswerRepository(BaseRepository[InspectionItemAnswer]):
    """Репозиторий для ответов на пункты чек-листа."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, InspectionItemAnswer)

    async def get_by_checklist(
        self, inspection_checklist_id: UUID
    ) -> List[InspectionItemAnswer]:
        """Получить все ответы для чек-листа."""
        result = await self.session.execute(
            select(InspectionItemAnswer)
            .where(
                InspectionItemAnswer.inspection_checklist_id == inspection_checklist_id
            )
            .order_by(InspectionItemAnswer.checklist_item_id)
        )
        return result.scalars().all()

    async def create_bulk(
        self,
        inspection_checklist_id: UUID,
        answers: List[dict],
    ) -> List[InspectionItemAnswer]:
        """Создать пакет ответов."""
        created = []
        for data in answers:
            answer = InspectionItemAnswer(
                inspection_checklist_id=inspection_checklist_id,
                checklist_item_id=data["checklist_item_id"],
                status=data["status"],
                na_subtype=data.get("na_subtype"),
                comment=data.get("comment"),
                is_offline=data.get("is_offline", False),
            )
            self.session.add(answer)
            created.append(answer)
        await self.session.flush()
        return created


class PhotoRepository(BaseRepository[InspectionPhoto]):
    """Репозиторий для фото."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, InspectionPhoto)

    async def get_by_answer(self, answer_id: UUID) -> List[InspectionPhoto]:
        """Получить все фото для ответа."""
        result = await self.session.execute(
            select(InspectionPhoto)
            .where(InspectionPhoto.answer_id == answer_id)
        )
        return result.scalars().all()


class AssignmentRepository(BaseRepository[InspectionAssignment]):
    """Репозиторий для назначений."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, InspectionAssignment)

    async def get_by_inspector(
        self,
        inspector_id: UUID,
        month: Optional[int] = None,
        year: Optional[int] = None,
    ) -> List[InspectionAssignment]:
        """Получить назначения инспектора."""
        stmt = select(InspectionAssignment).where(
            InspectionAssignment.inspector_id == inspector_id
        )
        if month:
            stmt = stmt.where(InspectionAssignment.month == month)
        if year:
            stmt = stmt.where(InspectionAssignment.year == year)
        result = await self.session.execute(stmt.order_by(InspectionAssignment.created_at.desc()))
        return result.scalars().all()


class MonthlyPlanRepository(BaseRepository[MonthlyPlan]):
    """Репозиторий для месячных планов."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, MonthlyPlan)

    async def get_with_items(
        self, plan_id: UUID
    ) -> Optional[MonthlyPlan]:
        """Получить план с элементами."""
        return await self.get_with_relations(plan_id, MonthlyPlan.items)

    async def get_by_period(
        self, year: int, month: int
    ) -> Optional[MonthlyPlan]:
        """Получить план по году и месяцу."""
        return await self.get_by_fields(year=year, month=month)


class EnterpriseRepository(BaseRepository[Enterprise]):
    """Репозиторий для предприятий."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, Enterprise)

    async def get_with_departments(self) -> List[Enterprise]:
        """Получить предприятия с подразделениями."""
        result = await self.session.execute(
            select(Enterprise)
            .options(selectinload(Enterprise.departments))
            .order_by(Enterprise.name)
        )
        return result.scalars().all()


class DepartmentRepository(BaseRepository[SubDepartment]):
    """Репозиторий для подразделений."""

    def __init__(self, session: AsyncSession):
        super().__init__(session, SubDepartment)

    async def get_by_enterprise(
        self, enterprise_id: UUID
    ) -> List[SubDepartment]:
        """Получить подразделения предприятия."""
        result = await self.session.execute(
            select(SubDepartment)
            .where(SubDepartment.enterprise_id == enterprise_id)
            .order_by(SubDepartment.order_index)
        )
        return result.scalars().all()
