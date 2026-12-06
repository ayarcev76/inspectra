from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from typing import List, Any
from uuid import UUID
from datetime import datetime, timezone

from ...core.dependencies import get_db
from ...api.deps import get_current_user
from ...models.inspection import (
    Inspection, InspectionChecklist, InspectionItemAnswer, InspectionPhoto,
    InspectionAssignment, MonthlyPlan, MonthlyPlanItem, Enterprise, SubDepartment
)
from ...models.checklist import Checklist
from ...core.constants import InspectionStatus, AnswerStatus, NAType, InspectionSource
from ...schemas.inspection import (
    InspectionCreate, InspectionUpdate, InspectionOut, InspectionListResponse,
    InspectionItemAnswerCreate, InspectionItemAnswerBulkCreate,
    InspectionItemAnswerOut, PhotoOut,
    InspectionAssignmentCreate, InspectionAssignmentUpdate,
    InspectionAssignmentOut, AssignmentListResponse,
    MonthlyPlanCreate, MonthlyPlanOut, MonthlyPlanItemOut,
    EnterpriseCreate, EnterpriseUpdate, EnterpriseOut,
    SubDepartmentCreate, SubDepartmentUpdate, SubDepartmentOut,
)

router = APIRouter(prefix="/inspections")


@router.get("/", response_model=InspectionListResponse)
async def list_inspections(
    skip: int = 0,
    limit: int = 100,
    status: str = None,
    enterprise_id: str = None,
    inspector_id: str = None,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Список инспекций с фильтрацией."""
    stmt = select(Inspection)
    count_stmt = select(func.count()).select_from(Inspection)

    if status:
        stmt = stmt.where(Inspection.status == status)
        count_stmt = count_stmt.where(Inspection.status == status)
    if enterprise_id:
        stmt = stmt.where(Inspection.enterprise_id == UUID(enterprise_id))
        count_stmt = count_stmt.where(Inspection.enterprise_id == UUID(enterprise_id))
    if inspector_id:
        stmt = stmt.where(Inspection.primary_inspector_id == UUID(inspector_id))
        count_stmt = count_stmt.where(Inspection.primary_inspector_id == UUID(inspector_id))

    count_result = await db.execute(count_stmt)
    total = count_result.scalar_one()

    stmt = stmt.offset(skip).limit(limit).order_by(Inspection.created_at.desc())
    result = await db.execute(stmt)
    inspections = result.scalars().all()

    return {"total": total, "skip": skip, "limit": limit, "items": list(inspections)}


# === Helper: serialize inspection to dict for manual responses ===
def _inspection_to_dict(inspection) -> dict:
    """Serialize Inspection ORM object to dict for JSON response."""
    return {
        "id": str(inspection.id),
        "enterprise_id": str(inspection.enterprise_id),
        "department_id": str(inspection.department_id) if inspection.department_id else None,
        "primary_inspector_id": str(inspection.primary_inspector_id),
        "secondary_inspector_id": str(inspection.secondary_inspector_id) if inspection.secondary_inspector_id else None,
        "work_order_no": inspection.work_order_no,
        "checklist_types": list(inspection.checklist_types) if inspection.checklist_types else [],
        "status": inspection.status,
        "started_at": inspection.started_at.isoformat() if inspection.started_at else None,
        "completed_at": inspection.completed_at.isoformat() if inspection.completed_at else None,
        "submitted_at": inspection.submitted_at.isoformat() if inspection.submitted_at else None,
        "created_at": inspection.created_at.isoformat() if inspection.created_at else None,
        "score": inspection.score,
        "violations_count": inspection.violations_count,
        "source": inspection.source,
    }


@router.get("/{inspection_id}", response_model=InspectionOut)
async def get_inspection(
    inspection_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Получить инспекцию по ID."""
    inspection = await db.get(Inspection, UUID(inspection_id))
    if not inspection:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")
    return inspection


def _inspection_checklist_to_dict(ic) -> dict:
    return {
        "id": str(ic.id),
        "inspection_id": str(ic.inspection_id),
        "checklist_id": str(ic.checklist_id),
        "checklist_type": ic.checklist_type_code,
        "status": ic.status,
        "started_at": ic.started_at.isoformat() if ic.started_at else None,
        "completed_at": ic.completed_at.isoformat() if ic.completed_at else None,
    }


@router.post("/", response_model=InspectionOut, status_code=201)
async def create_inspection(
    body: InspectionCreate,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Создать инспекцию."""
    inspection = Inspection(
        enterprise_id=UUID(body.enterprise_id),
        department_id=UUID(body.department_id) if body.department_id else None,
        primary_inspector_id=UUID(body.primary_inspector_id),
        secondary_inspector_id=UUID(body.secondary_inspector_id) if body.secondary_inspector_id else None,
        work_order_no=body.work_order_no,
        checklist_types=body.checklist_types,
        status=InspectionStatus.DRAFT,
        source=body.source or InspectionSource.WEB,
    )
    db.add(inspection)
    await db.flush()

    # Создаём InspectionChecklist для каждого типа
    for ct in body.checklist_types:
        ic = InspectionChecklist(
            inspection_id=inspection.id,
            checklist_type_code=ct,
            status=InspectionStatus.DRAFT,
        )
        db.add(ic)

    await db.flush()
    await db.refresh(inspection)
    return inspection


@router.patch("/{inspection_id}", response_model=InspectionOut)
async def update_inspection(
    inspection_id: str,
    body: InspectionUpdate,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Обновить инспекцию."""
    inspection = await db.get(Inspection, UUID(inspection_id))
    if not inspection:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")

    for field, value in body.model_dump(exclude_none=True).items():
        if field == "status" and value == InspectionStatus.IN_PROGRESS.value:
            inspection.started_at = inspection.started_at or datetime.now(timezone.utc)
        setattr(inspection, field, value)

    await db.flush()
    await db.refresh(inspection)
    return inspection


@router.post("/{inspection_id}/start", response_model=InspectionOut)
async def start_inspection(
    inspection_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Начать инспекцию (статус: in_progress)."""
    inspection = await db.get(Inspection, UUID(inspection_id))
    if not inspection:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")

    inspection.status = InspectionStatus.IN_PROGRESS
    inspection.started_at = inspection.started_at or datetime.now(timezone.utc)

    for ic in inspection.checklists:
        ic.status = InspectionStatus.IN_PROGRESS

    await db.flush()
    await db.refresh(inspection)
    return inspection


@router.post("/{inspection_id}/complete", response_model=InspectionOut)
async def complete_inspection(
    inspection_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Завершить инспекцию (статус: completed)."""
    inspection = await db.get(Inspection, UUID(inspection_id))
    if not inspection:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")

    inspection.status = InspectionStatus.COMPLETED
    inspection.completed_at = datetime.now(timezone.utc)

    for ic in inspection.checklists:
        ic.status = InspectionStatus.COMPLETED
        ic.completed_at = datetime.now(timezone.utc)

    await db.flush()
    await db.refresh(inspection)
    return inspection


@router.post("/{inspection_id}/sync", response_model=InspectionOut)
async def sync_answers(
    inspection_id: str,
    body: InspectionItemAnswerBulkCreate,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Пакетная отправка ответов с мобильного (batch sync)."""
    inspection = await db.get(Inspection, UUID(inspection_id))
    if not inspection:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")

    # Находим InspectionChecklist
    ic = await db.execute(
        select(InspectionChecklist).where(
            InspectionChecklist.id == UUID(body.inspection_checklist_id)
        )
    )
    ic = ic.scalar_one_or_none()
    if not ic:
        raise HTTPException(status_code=404, detail="Инспекция-чек-лист не найден")

    # Сохраняем ответы
    for ans_data in body.answers:
        answer = InspectionItemAnswer(
            inspection_checklist_id=UUID(body.inspection_checklist_id),
            checklist_item_id=UUID(ans_data.checklist_item_id),
            status=ans_data.status,
            na_subtype=ans_data.na_subtype,
            comment=ans_data.comment,
            is_offline=True,
        )
        db.add(answer)

    # Обновляем статус инспекции
    if inspection.status == InspectionStatus.DRAFT:
        inspection.status = InspectionStatus.IN_PROGRESS
        inspection.started_at = datetime.now(timezone.utc)

    await db.flush()
    await db.refresh(inspection)
    return inspection


# === Назначения (Assignments) ===

@router.get("/assignments/", response_model=AssignmentListResponse)
async def list_assignments(
    month: int = None,
    year: int = None,
    inspector_id: str = None,
    skip: int = 0,
    limit: int = 100,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Список назначений инспекций."""
    stmt = select(InspectionAssignment)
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

    count_result = await db.execute(count_stmt)
    total = count_result.scalar_one()

    stmt = stmt.offset(skip).limit(limit).order_by(InspectionAssignment.created_at.desc())
    result = await db.execute(stmt)
    assignments = result.scalars().all()

    return {"total": total, "skip": skip, "limit": limit, "items": list(assignments)}


@router.post("/assignments/", response_model=InspectionAssignmentOut, status_code=201)
async def create_assignment(
    body: InspectionAssignmentCreate,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Создать назначение инспекции."""
    assignment = InspectionAssignment(
        inspector_id=UUID(body.inspector_id),
        enterprise_id=UUID(body.enterprise_id),
        department_id=UUID(body.department_id) if body.department_id else None,
        checklist_type_code=body.checklist_type,
        planned_count=body.planned_count,
        month=body.month,
        year=body.year,
    )
    db.add(assignment)
    await db.flush()
    await db.refresh(assignment)
    return assignment


@router.patch("/assignments/{assignment_id}", response_model=InspectionAssignmentOut)
async def update_assignment(
    assignment_id: str,
    body: InspectionAssignmentUpdate,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Обновить назначение."""
    assignment = await db.get(InspectionAssignment, UUID(assignment_id))
    if not assignment:
        raise HTTPException(status_code=404, detail="Назначение не найдено")

    for field, value in body.model_dump(exclude_none=True).items():
        setattr(assignment, field, value)

    await db.flush()
    await db.refresh(assignment)
    return assignment


@router.delete("/assignments/{assignment_id}", status_code=204)
async def delete_assignment(
    assignment_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Удалить назначение."""
    assignment = await db.get(InspectionAssignment, UUID(assignment_id))
    if not assignment:
        raise HTTPException(status_code=404, detail="Назначение не найдено")
    await db.delete(assignment)


# === Monthly Plans ===

@router.get("/plans/", response_model=List[MonthlyPlanOut])
async def list_plans(
    year: int = None,
    month: int = None,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Список месячных планов."""
    stmt = select(MonthlyPlan).order_by(MonthlyPlan.year.desc(), MonthlyPlan.month.desc())
    if year:
        stmt = stmt.where(MonthlyPlan.year == year)
    if month:
        stmt = stmt.where(MonthlyPlan.month == month)

    result = await db.execute(stmt)
    plans = result.scalars().all()
    return list(plans)


@router.post("/plans/", response_model=MonthlyPlanOut, status_code=201)
async def create_plan(
    body: MonthlyPlanCreate,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Создать месячный план."""
    plan = MonthlyPlan(
        year=body.year,
        month=body.month,
        status=InspectionStatus.DRAFT,
    )
    db.add(plan)
    await db.flush()

    for item_data in body.items:
        item = MonthlyPlanItem(
            plan_id=plan.id,
            checklist_type_code=item_data.checklist_type,
            planned_count=item_data.planned_count,
        )
        db.add(item)

    await db.flush()
    await db.refresh(plan)
    return plan


# === Enterprises ===

@router.get("/enterprises/", response_model=List[EnterpriseOut])
async def list_enterprises(
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Список предприятий."""
    result = await db.execute(select(Enterprise).order_by(Enterprise.name))
    return list(result.scalars().all())


@router.post("/enterprises/", response_model=EnterpriseOut, status_code=201)
async def create_enterprise(
    body: EnterpriseCreate,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Создать предприятие."""
    enterprise = Enterprise(name=body.name, address=body.address)
    db.add(enterprise)
    await db.flush()
    await db.refresh(enterprise)
    return enterprise


# === SubDepartments ===

@router.get("/departments/", response_model=List[SubDepartmentOut])
async def list_departments(
    enterprise_id: str = None,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Список подразделений."""
    stmt = select(SubDepartment).order_by(SubDepartment.order_index)
    if enterprise_id:
        stmt = stmt.where(SubDepartment.enterprise_id == UUID(enterprise_id))

    result = await db.execute(stmt)
    return list(result.scalars().all())


@router.post("/departments/", response_model=SubDepartmentOut, status_code=201)
async def create_department(
    body: SubDepartmentCreate,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Создать подразделение."""
    dept = SubDepartment(
        enterprise_id=UUID(body.enterprise_id),
        parent_id=UUID(body.parent_id) if body.parent_id else None,
        name=body.name,
        order_index=body.order_index,
    )
    db.add(dept)
    await db.flush()
    await db.refresh(dept)
    return dept
