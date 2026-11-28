"""InspectionService — бизнес-логика инспекций."""

from datetime import datetime, timezone
from typing import Optional, List, Dict, Any, Tuple
from uuid import UUID

from ..core.constants import InspectionStatus
from ..repositories.inspection_repo import (
    InspectionRepository,
    InspectionAnswerRepository,
    PhotoRepository,
    AssignmentRepository,
    MonthlyPlanRepository,
    EnterpriseRepository,
    DepartmentRepository,
)


class InspectionService:
    """Сервис для работы с инспекциями."""

    def __init__(
        self,
        inspection_repo: InspectionRepository,
        answer_repo: InspectionAnswerRepository,
        photo_repo: PhotoRepository,
    ):
        self.inspection_repo = inspection_repo
        self.answer_repo = answer_repo
        self.photo_repo = photo_repo

    # ── CRUD инспекций ────────────────────────────────────────────

    async def list(
        self,
        skip: int = 0,
        limit: int = 100,
        filters: Optional[Dict[str, Any]] = None,
    ) -> Tuple[List[Dict[str, Any]], int]:
        """Получить список инспекций."""
        inspections, total = await self.inspection_repo.list_with_checklists(skip, limit, filters)
        return [self._inspection_to_dict(i) for i in inspections], total

    async def get_by_id(self, inspection_id: UUID) -> Optional[Dict[str, Any]]:
        """Получить инспекцию с чек-листами."""
        inspection = await self.inspection_repo.get_with_checklists(inspection_id)
        return self._inspection_to_dict(inspection) if inspection else None

    async def create(
        self,
        enterprise_id: UUID,
        primary_inspector_id: UUID,
        checklist_types: List[str],
        department_id: Optional[UUID] = None,
        secondary_inspector_id: Optional[UUID] = None,
        work_order_no: Optional[str] = None,
        source: str = "web",
    ) -> Dict[str, Any]:
        """Создать инспекцию."""
        inspection = await self.inspection_repo.create(
            enterprise_id=enterprise_id,
            department_id=department_id,
            primary_inspector_id=primary_inspector_id,
            secondary_inspector_id=secondary_inspector_id,
            work_order_no=work_order_no,
            checklist_types=checklist_types,
            status=InspectionStatus.DRAFT.value,
            source=source,
        )
        return self._inspection_to_dict(inspection)

    async def update(
        self,
        inspection_id: UUID,
        **data,
    ) -> Optional[Dict[str, Any]]:
        """Обновить инспекцию."""
        inspection = await self.inspection_repo.update(inspection_id, **data)
        return self._inspection_to_dict(inspection) if inspection else None

    async def delete(self, inspection_id: UUID) -> bool:
        """Удалить инспекцию."""
        return await self.inspection_repo.delete(inspection_id)

    # ── Жизненный цикл ────────────────────────────────────────────

    async def start(self, inspection_id: UUID) -> Optional[Dict[str, Any]]:
        """Начать инспекцию."""
        inspection = await self.inspection_repo.get_by_id(inspection_id)
        if not inspection:
            return None
        if inspection.status != InspectionStatus.DRAFT.value:
            raise ValueError(f"Инспекция в статусе {inspection.status}, нельзя начать")

        now = datetime.now(timezone.utc)
        inspection.status = InspectionStatus.IN_PROGRESS.value
        inspection.started_at = now

        for ic in inspection.checklists:
            ic.status = InspectionStatus.IN_PROGRESS.value
            ic.started_at = now

        return self._inspection_to_dict(inspection)

    async def complete(self, inspection_id: UUID) -> Optional[Dict[str, Any]]:
        """Завершить инспекцию."""
        inspection = await self.inspection_repo.get_by_id(inspection_id)
        if not inspection:
            return None
        if inspection.status != InspectionStatus.IN_PROGRESS.value:
            raise ValueError(f"Инспекция в статусе {inspection.status}, нельзя завершить")

        now = datetime.now(timezone.utc)
        inspection.status = InspectionStatus.COMPLETED.value
        inspection.completed_at = now

        violations = await self.inspection_repo.get_violations_count(inspection_id)
        inspection.violations_count = violations

        for ic in inspection.checklists:
            ic.status = InspectionStatus.COMPLETED.value
            ic.completed_at = now

        return self._inspection_to_dict(inspection)

    # ── Ответы ────────────────────────────────────────────────────

    async def sync_answers(
        self,
        inspection_checklist_id: UUID,
        answers: List[Dict[str, Any]],
    ) -> Dict[str, Any]:
        """Пакетная отправка ответов (offline sync)."""
        created = await self.answer_repo.create_bulk(inspection_checklist_id, answers)
        return {"created": len(created)}

    async def get_answers(self, inspection_checklist_id: UUID) -> List[Dict[str, Any]]:
        """Получить ответы для чек-листа."""
        answers = await self.answer_repo.get_by_checklist(inspection_checklist_id)
        return [self._answer_to_dict(a) for a in answers]

    # ── Фото ──────────────────────────────────────────────────────

    async def get_photos(self, answer_id: UUID) -> List[Dict[str, Any]]:
        """Получить фото для ответа."""
        photos = await self.photo_repo.get_by_answer(answer_id)
        return [self._photo_to_dict(p) for p in photos]

    # ── Dashboard ─────────────────────────────────────────────────

    async def get_dashboard_stats(self) -> Dict[str, Any]:
        """Статистика для дашборда."""
        return await self.inspection_repo.get_dashboard_stats()

    # ── Вспомогательные ───────────────────────────────────────────

    def _inspection_to_dict(self, inspection) -> Dict[str, Any]:
        """Преобразовать инспекцию в словарь."""
        return {
            "id": str(inspection.id),
            "enterprise_id": str(inspection.enterprise_id),
            "department_id": str(inspection.department_id) if inspection.department_id else None,
            "primary_inspector_id": str(inspection.primary_inspector_id),
            "secondary_inspector_id": str(inspection.secondary_inspector_id) if inspection.secondary_inspector_id else None,
            "work_order_no": inspection.work_order_no,
            "checklist_types": inspection.checklist_types,
            "status": inspection.status,
            "started_at": inspection.started_at.isoformat() if inspection.started_at else None,
            "completed_at": inspection.completed_at.isoformat() if inspection.completed_at else None,
            "created_at": inspection.created_at.isoformat() if inspection.created_at else None,
            "violations_count": inspection.violations_count,
            "source": inspection.source,
            "checklists": [
                {
                    "id": str(ic.id),
                    "checklist_type": ic.checklist_type,
                    "status": ic.status,
                    "started_at": ic.started_at.isoformat() if ic.started_at else None,
                    "completed_at": ic.completed_at.isoformat() if ic.completed_at else None,
                }
                for ic in (inspection.checklists or [])
            ],
        }

    def _answer_to_dict(self, answer) -> Dict[str, Any]:
        return {
            "id": str(answer.id),
            "checklist_item_id": str(answer.checklist_item_id),
            "status": answer.status,
            "na_subtype": answer.na_subtype,
            "comment": answer.comment,
            "answered_at": answer.answered_at.isoformat() if answer.answered_at else None,
            "is_offline": answer.is_offline,
        }

    def _photo_to_dict(self, photo) -> Dict[str, Any]:
        return {
            "id": str(photo.id),
            "answer_id": str(photo.answer_id),
            "file_url": photo.file_url,
            "file_size": photo.file_size,
            "mime_type": photo.mime_type,
        }


class AssignmentService:
    """Сервис для назначений инспекций."""

    def __init__(self, assignment_repo: AssignmentRepository):
        self.assignment_repo = assignment_repo

    async def list(
        self,
        inspector_id: Optional[UUID] = None,
        month: Optional[int] = None,
        year: Optional[int] = None,
        skip: int = 0,
        limit: int = 100,
    ) -> Tuple[List[Dict[str, Any]], int]:
        """Список назначений."""
        filters = {}
        if inspector_id:
            filters["inspector_id"] = inspector_id
        if month:
            filters["month"] = month
        if year:
            filters["year"] = year

        return await self.assignment_repo.list(
            skip=skip,
            limit=limit,
            filters=filters,
            order_by=AssignmentRepository.__bases__[0].__class__.__dict__.get('model', None),
        )

    async def create(
        self,
        inspector_id: UUID,
        enterprise_id: UUID,
        checklist_type: str,
        month: int,
        year: int,
        planned_count: int = 1,
        department_id: Optional[UUID] = None,
    ) -> Dict[str, Any]:
        """Создать назначение."""
        assignment = await self.assignment_repo.create(
            inspector_id=inspector_id,
            enterprise_id=enterprise_id,
            department_id=department_id,
            checklist_type=checklist_type,
            planned_count=planned_count,
            month=month,
            year=year,
        )
        return self._to_dict(assignment)

    def _to_dict(self, assignment):
        return {
            "id": str(assignment.id),
            "inspector_id": str(assignment.inspector_id),
            "enterprise_id": str(assignment.enterprise_id),
            "department_id": str(assignment.department_id) if assignment.department_id else None,
            "checklist_type": assignment.checklist_type,
            "planned_count": assignment.planned_count,
            "completed_count": assignment.completed_count,
            "status": assignment.status,
            "month": assignment.month,
            "year": assignment.year,
        }


class EnterpriseService:
    """Сервис для предприятий и подразделений."""

    def __init__(
        self,
        enterprise_repo: EnterpriseRepository,
        department_repo: DepartmentRepository,
    ):
        self.enterprise_repo = enterprise_repo
        self.department_repo = department_repo

    async def list(self) -> List[Dict[str, Any]]:
        """Список предприятий."""
        result = await self.enterprise_repo.session.execute(
            __import__('sqlalchemy').select(
                __import__('sqlalchemy').models.inspection.Enterprise
            ).order_by(
                __import__('sqlalchemy').models.inspection.Enterprise.name
            )
        )
        return [
            {
                "id": str(e.id),
                "name": e.name,
                "address": e.address,
                "is_active": e.is_active,
                "created_at": e.created_at.isoformat() if e.created_at else None,
            }
            for e in result.scalars().all()
        ]

    async def create(self, name: str, address: Optional[str] = None) -> Dict[str, Any]:
        """Создать предприятие."""
        enterprise = await self.enterprise_repo.create(name=name, address=address)
        return {
            "id": str(enterprise.id),
            "name": enterprise.name,
            "address": enterprise.address,
            "is_active": enterprise.is_active,
        }

    async def list_departments(self, enterprise_id: UUID) -> List[Dict[str, Any]]:
        """Список подразделений."""
        departments = await self.department_repo.get_by_enterprise(enterprise_id)
        return [
            {
                "id": str(d.id),
                "enterprise_id": str(d.enterprise_id),
                "parent_id": str(d.parent_id) if d.parent_id else None,
                "name": d.name,
                "order_index": d.order_index,
                "is_active": d.is_active,
            }
            for d in departments
        ]

    async def create_department(
        self,
        enterprise_id: UUID,
        name: str,
        order_index: int = 0,
        parent_id: Optional[UUID] = None,
    ) -> Dict[str, Any]:
        """Создать подразделение."""
        dept = await self.department_repo.create(
            enterprise_id=enterprise_id,
            name=name,
            order_index=order_index,
            parent_id=parent_id,
        )
        return {
            "id": str(dept.id),
            "enterprise_id": str(dept.enterprise_id),
            "parent_id": str(dept.parent_id) if dept.parent_id else None,
            "name": dept.name,
            "order_index": dept.order_index,
            "is_active": dept.is_active,
        }
