from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from typing import Optional, List, Tuple
from uuid import UUID

from ..models.inspection import (
    Inspection, InspectionChecklist, InspectionItemAnswer, InspectionPhoto,
    InspectionAssignment, MonthlyPlan, MonthlyPlanItem,
)
from ..core.constants import InspectionStatus


class InspectionRepository:
    """Репозиторий для работы с инспекциями."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def get_by_id(self, id: str) -> Optional[Inspection]:
        return await self.session.get(Inspection, UUID(id))

    async def list(
        self,
        skip: int = 0,
        limit: int = 100,
        status: str = None,
        enterprise_id: str = None,
        inspector_id: str = None,
    ) -> Tuple[List[Inspection], int]:
        stmt = select(Inspection).order_by(Inspection.created_at.desc())
        count_stmt = select(func.count()).select_from(Inspection)

        filters = {}
        if status:
            filters["status"] = status
        if enterprise_id:
            filters["enterprise_id"] = UUID(enterprise_id)
        if inspector_id:
            filters["primary_inspector_id"] = UUID(inspector_id)

        for field, value in filters.items():
            if value is not None:
                stmt = stmt.where(getattr(Inspection, field) == value)
                count_stmt = count_stmt.where(getattr(Inspection, field) == value)

        count_result = await self.session.execute(count_stmt)
        total = count_result.scalar_one()

        stmt = stmt.offset(skip).limit(limit)
        result = await self.session.execute(stmt)
        items = result.scalars().all()
        return list(items), total

    async def create(
        self,
        enterprise_id: str,
        primary_inspector_id: str,
        checklist_types: list,
        department_id: str = None,
        secondary_inspector_id: str = None,
        work_order_no: str = None,
    ) -> Inspection:
        inspection = Inspection(
            enterprise_id=UUID(enterprise_id),
            primary_inspector_id=UUID(primary_inspector_id),
            department_id=UUID(department_id) if department_id else None,
            secondary_inspector_id=UUID(secondary_inspector_id) if secondary_inspector_id else None,
            work_order_no=work_order_no,
            checklist_types=checklist_types,
            status=InspectionStatus.DRAFT,
        )
        self.session.add(inspection)
        await self.session.flush()

        for ct in checklist_types:
            ic = InspectionChecklist(
                inspection_id=inspection.id,
                checklist_type=ct,
                status=InspectionStatus.DRAFT,
            )
            self.session.add(ic)

        await self.session.flush()
        await self.session.refresh(inspection)
        return inspection

    async def update(self, id: str, **kwargs) -> Inspection:
        inspection = await self.get_by_id(id)
        if not inspection:
            raise ValueError("Инспекция не найдена")

        for key, value in kwargs.items():
            if hasattr(inspection, key):
                setattr(inspection, key, value)

        await self.session.flush()
        await self.session.refresh(inspection)
        return inspection

    async def update_status(self, id: str, status: str) -> Inspection:
        inspection = await self.get_by_id(id)
        if not inspection:
            raise ValueError("Инспекция не найдена")

        inspection.status = status
        await self.session.flush()
        await self.session.refresh(inspection)
        return inspection

    async def delete(self, id: str):
        inspection = await self.get_by_id(id)
        if inspection:
            await self.session.delete(inspection)


class AssignmentRepository:
    """Репозиторий для работы с назначениями."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def get_by_id(self, id: str) -> Optional[InspectionAssignment]:
        return await self.session.get(InspectionAssignment, UUID(id))

    async def list(
        self,
        skip: int = 0,
        limit: int = 100,
        month: int = None,
        year: int = None,
        inspector_id: str = None,
    ) -> Tuple[List[InspectionAssignment], int]:
        stmt = select(InspectionAssignment).order_by(InspectionAssignment.created_at.desc())
        count_stmt = select(func.count()).select_from(InspectionAssignment)

        if month:
            stmt = stmt.where(InspectionAssignment.month == month)
            count_stmt = count_stmt.where(InspectionAssignment.month == month)
        if year:
            stmt = stmt.where(InspectionAssignment.year == year)
            count_stmt = count_stmt.where(InspectionAssignment.year == year)
        if inspector_id:
            stmt = stmt.where(InspectionAssignment.inspector_id == UUID(inspector_id))
            count_stmt = count_stmt.where(InspectionAssignment.inspector_id == UUID(inspector_id))

        count_result = await self.session.execute(count_stmt)
        total = count_result.scalar_one()

        stmt = stmt.offset(skip).limit(limit)
        result = await self.session.execute(stmt)
        items = result.scalars().all()
        return list(items), total

    async def create(
        self,
        inspector_id: str,
        enterprise_id: str,
        checklist_type: str,
        planned_count: int,
        month: int,
        year: int,
        department_id: str = None,
    ) -> InspectionAssignment:
        assignment = InspectionAssignment(
            inspector_id=UUID(inspector_id),
            enterprise_id=UUID(enterprise_id),
            department_id=UUID(department_id) if department_id else None,
            checklist_type=checklist_type,
            planned_count=planned_count,
            month=month,
            year=year,
        )
        self.session.add(assignment)
        await self.session.flush()
        await self.session.refresh(assignment)
        return assignment

    async def update(self, id: str, **kwargs) -> InspectionAssignment:
        assignment = await self.get_by_id(id)
        if not assignment:
            raise ValueError("Назначение не найдено")

        for key, value in kwargs.items():
            if hasattr(assignment, key):
                setattr(assignment, key, value)

        await self.session.flush()
        await self.session.refresh(assignment)
        return assignment

    async def delete(self, id: str):
        assignment = await self.get_by_id(id)
        if assignment:
            await self.session.delete(assignment)
