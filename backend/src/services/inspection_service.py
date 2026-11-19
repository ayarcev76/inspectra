from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from uuid import UUID
from datetime import datetime

from ..models.inspection import (
    Inspection, InspectionChecklist, InspectionItemAnswer, InspectionPhoto,
    InspectionAssignment, MonthlyPlan, MonthlyPlanItem
)
from ..models.checklist import ChecklistItem, ChecklistNormativeRef
from ..core.constants import InspectionStatus, AnswerStatus, NAType


class InspectionService:
    """Сервис работы с инспекциями."""

    def __init__(self, db: AsyncSession):
        self.db = db

    # === Создание и обновление ===

    async def create(
        self,
        enterprise_id: str,
        primary_inspector_id: str,
        checklist_types: list,
        department_id: str = None,
        secondary_inspector_id: str = None,
        work_order_no: str = None,
    ) -> Inspection:
        """Создать новую инспекцию."""
        inspection = Inspection(
            enterprise_id=UUID(enterprise_id),
            primary_inspector_id=UUID(primary_inspector_id),
            department_id=UUID(department_id) if department_id else None,
            secondary_inspector_id=UUID(secondary_inspector_id) if secondary_inspector_id else None,
            work_order_no=work_order_no,
            checklist_types=checklist_types,
            status=InspectionStatus.DRAFT,
        )
        self.db.add(inspection)
        await self.db.flush()

        for ct in checklist_types:
            ic = InspectionChecklist(
                inspection_id=inspection.id,
                checklist_type=ct,
                status=InspectionStatus.DRAFT,
            )
            self.db.add(ic)

        await self.db.flush()
        await self.db.refresh(inspection)
        return inspection

    async def get_by_id(self, inspection_id: str) -> Inspection | None:
        """Получить инспекцию по ID."""
        return await self.db.get(Inspection, UUID(inspection_id))

    async def list(self, skip=0, limit=100, **filters):
        """Список инспекций с фильтрацией."""
        stmt = select(Inspection).order_by(Inspection.created_at.desc()).offset(skip).limit(limit)

        if filters.get("status"):
            stmt = stmt.where(Inspection.status == filters["status"])
        if filters.get("enterprise_id"):
            stmt = stmt.where(Inspection.enterprise_id == UUID(filters["enterprise_id"]))
        if filters.get("inspector_id"):
            stmt = stmt.where(Inspection.primary_inspector_id == UUID(filters["inspector_id"]))

        result = await self.db.execute(stmt)
        return result.scalars().all()

    async def get_total_count(self, **filters):
        """Получить общее количество инспекций с фильтрацией."""
        stmt = select(func.count()).select_from(Inspection)

        if filters.get("status"):
            stmt = stmt.where(Inspection.status == filters["status"])
        if filters.get("enterprise_id"):
            stmt = stmt.where(Inspection.enterprise_id == UUID(filters["enterprise_id"]))

        result = await self.db.execute(stmt)
        return result.scalar_one()

    # === Жизненный цикл ===

    async def start(self, inspection_id: str) -> Inspection:
        """Начать инспекцию."""
        inspection = await self.db.get(Inspection, UUID(inspection_id))
        if not inspection:
            raise ValueError("Инспекция не найдена")

        inspection.status = InspectionStatus.IN_PROGRESS
        inspection.started_at = inspection.started_at or datetime.utcnow()

        for ic in inspection.checklists:
            ic.status = InspectionStatus.IN_PROGRESS

        await self.db.flush()
        await self.db.refresh(inspection)
        return inspection

    async def complete(self, inspection_id: str) -> Inspection:
        """Завершить инспекцию (мобильное приложение)."""
        inspection = await self.db.get(Inspection, UUID(inspection_id))
        if not inspection:
            raise ValueError("Инспекция не найдена")

        inspection.status = InspectionStatus.COMPLETED
        inspection.completed_at = datetime.utcnow()

        for ic in inspection.checklists:
            ic.status = InspectionStatus.COMPLETED
            ic.completed_at = datetime.utcnow()

        await self.db.flush()
        await self.db.refresh(inspection)
        return inspection

    async def submit(self, inspection_id: str) -> Inspection:
        """Отправить инспекцию (синхронизация с сервером)."""
        inspection = await self.db.get(Inspection, UUID(inspection_id))
        if not inspection:
            raise ValueError("Инспекция не найдена")

        inspection.status = InspectionStatus.SUBMITTED
        inspection.submitted_at = datetime.utcnow()

        await self.db.flush()
        await self.db.refresh(inspection)
        return inspection

    # === Ответы на пункты ===

    async def add_answer(
        self,
        inspection_checklist_id: str,
        checklist_item_id: str,
        status: str,
        na_subtype: str = None,
        comment: str = None,
        is_offline: bool = False,
    ) -> InspectionItemAnswer:
        """Добавить ответ на пункт чек-листа."""
        answer = InspectionItemAnswer(
            inspection_checklist_id=UUID(inspection_checklist_id),
            checklist_item_id=UUID(checklist_item_id),
            status=status,
            na_subtype=na_subtype,
            comment=comment,
            is_offline=is_offline,
            answered_at=datetime.utcnow(),
        )
        self.db.add(answer)
        await self.db.flush()
        await self.db.refresh(answer)
        return answer

    async def bulk_add_answers(
        self,
        inspection_checklist_id: str,
        answers: list,
    ) -> list:
        """Пакетное добавление ответов."""
        result = []
        for ans_data in answers:
            answer = InspectionItemAnswer(
                inspection_checklist_id=UUID(inspection_checklist_id),
                checklist_item_id=UUID(ans_data["checklist_item_id"]),
                status=ans_data["status"],
                na_subtype=ans_data.get("na_subtype"),
                comment=ans_data.get("comment"),
                is_offline=ans_data.get("is_offline", False),
                answered_at=datetime.utcnow(),
            )
            self.db.add(answer)
            result.append(answer)

        await self.db.flush()
        for item in result:
            await self.db.refresh(item)
        return result

    async def get_answers_by_checklist(self, inspection_checklist_id: str) -> list:
        """Получить все ответы для инспекция-чек-листа."""
        result = await self.db.execute(
            select(InspectionItemAnswer)
            .where(InspectionItemAnswer.inspection_checklist_id == UUID(inspection_checklist_id))
        )
        return result.scalars().all()

    # === Расчёт времени ===

    async def estimate_duration(self, inspection_id: str) -> dict:
        """Предварительный расчёт времени на инспекцию."""
        inspection = await self.db.get(Inspection, UUID(inspection_id))
        if not inspection:
            raise ValueError("Инспекция не найдена")

        total_base_time = 0
        total_weight = 0
        item_count = 0
        fail_time = 0

        for ic in inspection.checklists:
            answers = await self.get_answers_by_checklist(str(ic.id))

            for answer in answers:
                item = await self.db.get(ChecklistItem, answer.checklist_item_id)
                if not item:
                    continue

                time_est = item.time_estimate
                if not time_est:
                    time_est_seconds = 15
                    weight = 1.0
                else:
                    time_est_seconds = time_est.estimated_seconds
                    weight = time_est.weight

                total_base_time += time_est_seconds * weight
                total_weight += weight
                item_count += 1

                # Время на фото для нарушений
                if answer.status == AnswerStatus.FAIL.value or answer.na_subtype == NAType.NO_DATA.value:
                    fail_time += 60  # 60 сек на фото

        return {
            "items_count": item_count,
            "base_time_seconds": total_base_time,
            "fail_time_seconds": fail_time,
            "total_estimated_seconds": total_base_time + fail_time,
            "average_weight": total_weight / item_count if item_count > 0 else 1.0,
        }
