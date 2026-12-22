from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import and_, select, func
from sqlalchemy.orm import selectinload
from typing import List, Optional, Any
from uuid import UUID
from datetime import date, datetime, time, timedelta, timezone

from ...core.dependencies import get_db
from ...api.deps import (
    get_current_user,
    get_current_user_full,
    inspection_scope_condition,
    ensure_enterprise_access,
    restricted_department_ids,
    role_names,
    is_admin,
)
from ...models.inspection import (
    Inspection, InspectionChecklist, InspectionItemAnswer, InspectionPhoto,
    SubDepartment,
)
from ...models.organization import ContractorOrganization
from ...models.checklist import ChecklistItem, ChecklistNormativeRef
from ...core.constants import AnswerStatus

router = APIRouter(prefix="/reports")


@router.get("/weekly/{week_start}")
async def get_weekly_report(
    week_start: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """
    Получить сводку за неделю (отчетный период: понедельник — воскресенье).
    week_start формат: YYYY-MM-DD
    """
    from datetime import datetime

    start_date = datetime.strptime(week_start, "%Y-%m-%d")
    end_date = start_date + timedelta(days=6)

    scope_condition = await inspection_scope_condition(db, user)

    # Общая статистика
    stmt = select(Inspection).where(
        Inspection.started_at >= start_date,
        Inspection.started_at <= end_date,
    ).options(
        selectinload(Inspection.checklists)
        .selectinload(InspectionChecklist.answers)
    )
    if scope_condition is not None:
        stmt = stmt.where(scope_condition)

    result = await db.execute(stmt)
    inspections = result.scalars().all()

    total = len(inspections)
    completed = sum(1 for i in inspections if i.status == "completed")

    # Статистика по ответам
    total_answers = 0
    pass_count = 0
    fail_count = 0
    na_count = 0

    for inspection in inspections:
        for ic in inspection.checklists:
            for answer in ic.answers:
                total_answers += 1
                if answer.status == AnswerStatus.PASS.value:
                    pass_count += 1
                elif answer.status == AnswerStatus.FAIL.value:
                    fail_count += 1
                elif answer.status == AnswerStatus.NA.value:
                    na_count += 1

    # Процент прохождения
    pass_rate = (pass_count / total_answers * 100) if total_answers > 0 else 0

    # Нарушения по категориям — batch-load всех ChecklistItem одним запросом (N+1 fix)
    fail_item_ids = set()
    for inspection in inspections:
        for ic in inspection.checklists:
            for answer in ic.answers:
                if answer.status == AnswerStatus.FAIL.value:
                    fail_item_ids.add(answer.checklist_item_id)

    category_map: dict[UUID, str] = {}
    if fail_item_ids:
        items_result = await db.execute(
            select(ChecklistItem.id, ChecklistItem.category)
            .where(ChecklistItem.id.in_(fail_item_ids))
        )
        category_map = {row.id: row.category for row in items_result.all()}

    violations_by_category = {}
    for inspection in inspections:
        for ic in inspection.checklists:
            for answer in ic.answers:
                if answer.status == AnswerStatus.FAIL.value:
                    category = category_map.get(answer.checklist_item_id)
                    if category:
                        violations_by_category[category] = violations_by_category.get(category, 0) + 1

    return {
        "week_start": week_start,
        "week_end": end_date.strftime("%Y-%m-%d"),
        "total_inspections": total,
        "completed_inspections": completed,
        "pass_rate": round(pass_rate, 2),
        "total_answers": total_answers,
        "pass_count": pass_count,
        "fail_count": fail_count,
        "na_count": na_count,
        "violations_by_category": violations_by_category,
    }


@router.get("/monthly/inspector/{inspector_id}")
async def get_inspector_monthly_report(
    inspector_id: str,
    year: Optional[int] = None,
    month: Optional[int] = None,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """
    Получить ежемесячный отчёт инспектора.
    По умолчанию — текущий месяц.
    """
    from datetime import datetime

    target_id = UUID(inspector_id)
    if not is_admin(user) and target_id != user.id:
        roles = role_names(user)
        if not ({"coordinator", "scheduler"} & roles):
            raise HTTPException(status_code=403, detail="Нет доступа к отчёту другого инспектора")

    now = datetime.now()
    if year is None:
        year = now.year
    if month is None:
        month = now.month

    # Определяем диапазон месяца
    start_date = datetime(year, month, 1)
    if month == 12:
        end_date = datetime(year + 1, 1, 1) - timedelta(days=1)
    else:
        end_date = datetime(year, month + 1, 1) - timedelta(days=1)

    # Инспекции этого инспектора
    scope_condition = await inspection_scope_condition(db, user)
    stmt = select(Inspection).where(
        Inspection.primary_inspector_id == target_id,
        Inspection.started_at >= start_date,
        Inspection.started_at <= end_date,
    ).options(
        selectinload(Inspection.checklists)
        .selectinload(InspectionChecklist.answers)
    )
    if scope_condition is not None:
        stmt = stmt.where(scope_condition)

    result = await db.execute(stmt)
    inspections = result.scalars().all()

    total = len(inspections)
    completed = sum(1 for i in inspections if i.status == "completed")

    # Статистика по ответам
    total_answers = 0
    pass_count = 0
    fail_count = 0

    for inspection in inspections:
        for ic in inspection.checklists:
            for answer in ic.answers:
                total_answers += 1
                if answer.status == AnswerStatus.PASS.value:
                    pass_count += 1
                elif answer.status == AnswerStatus.FAIL.value:
                    fail_count += 1

    pass_rate = (pass_count / total_answers * 100) if total_answers > 0 else 0

    # Сводка по типам работ
    by_type = {}
    for inspection in inspections:
        for ct in inspection.checklist_types:
            by_type[ct] = by_type.get(ct, 0) + 1

    return {
        "inspector_id": inspector_id,
        "year": year,
        "month": month,
        "period": f"{month:02d}/{year}",
        "total_inspections": total,
        "completed_inspections": completed,
        "pass_rate": round(pass_rate, 2),
        "total_answers": total_answers,
        "pass_count": pass_count,
        "fail_count": fail_count,
        "inspections_by_type": by_type,
    }


@router.get("/dashboard/summary")
async def get_dashboard_summary(
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
    enterprise_id: Optional[UUID] = None,
    department_id: Optional[UUID] = None,
    date_from: Optional[date] = None,
    date_to: Optional[date] = None,
):
    """Сводная статистика для дашборда.

    Агрегаты видны всем авторизованным пользователям: дашборд общий.
    Список последних инспекций — это «проваливание вглубь», он фильтруется
    по scope, чтобы не раскрывать чужие объекты.
    Поддерживает фильтры по предприятию, подразделению и дате создания
    инспекции (date_from/date_to включительно).
    """
    if date_from and date_to and date_from > date_to:
        raise HTTPException(
            status_code=422,
            detail="Дата начала периода не может быть позже даты окончания",
        )

    if enterprise_id is not None:
        await ensure_enterprise_access(db, user, enterprise_id)
    if department_id is not None:
        department = await db.get(SubDepartment, department_id)
        if department is None:
            raise HTTPException(status_code=404, detail="Подразделение не найдено")
        await ensure_enterprise_access(db, user, department.enterprise_id)
        if enterprise_id is not None and department.enterprise_id != enterprise_id:
            raise HTTPException(
                status_code=422,
                detail="Подразделение не принадлежит выбранному предприятию",
            )
        restricted = restricted_department_ids(user)
        if restricted is not None:
            dept_rows = (
                await db.execute(
                    select(SubDepartment.id, SubDepartment.parent_id).where(
                        SubDepartment.enterprise_id == department.enterprise_id
                    )
                )
            ).all()
            allowed = {dept_id for dept_id, _ in dept_rows if dept_id in restricted}
            changed = True
            while changed:
                changed = False
                for dept_id, parent_id in dept_rows:
                    if dept_id not in allowed and parent_id in allowed:
                        allowed.add(dept_id)
                        changed = True
            if department_id not in allowed:
                raise HTTPException(
                    status_code=403,
                    detail="Нет доступа к выбранному подразделению",
                )

    scope_condition = await inspection_scope_condition(db, user)

    filters = []
    if enterprise_id is not None:
        filters.append(Inspection.enterprise_id == enterprise_id)
    if department_id is not None:
        filters.append(Inspection.department_id == department_id)
    if date_from is not None:
        filters.append(
            Inspection.created_at
            >= datetime.combine(date_from, time.min, tzinfo=timezone.utc)
        )
    if date_to is not None:
        filters.append(
            Inspection.created_at
            < datetime.combine(date_to + timedelta(days=1), time.min, tzinfo=timezone.utc)
        )

    # Общее количество инспекций по статусам — без фильтра по scope
    status_stmt = select(Inspection.status, func.count(Inspection.id))
    if filters:
        status_stmt = status_stmt.where(*filters)
    status_stmt = status_stmt.group_by(Inspection.status)
    result = await db.execute(status_stmt)
    status_stats = dict(result.all())

    # Агрегаты по всей системе: нарушения и средняя оценка
    totals_stmt = select(
        func.count(Inspection.id),
        func.coalesce(func.sum(Inspection.violations_count), 0),
        func.avg(Inspection.score),
    )
    if filters:
        totals_stmt = totals_stmt.where(*filters)
    total_inspections, violations_count, avg_score = (await db.execute(totals_stmt)).one()

    # Последние 10 инспекций — только доступные пользователю
    recent_stmt = select(Inspection).order_by(Inspection.created_at.desc()).limit(10)
    if filters:
        recent_stmt = recent_stmt.where(*filters)
    if scope_condition is not None:
        recent_stmt = recent_stmt.where(scope_condition)
    result = await db.execute(recent_stmt)
    recent_inspections = result.scalars().all()

    # Рейтинг подрядных организаций:
    # (количество инспекций / количество нарушений) * 100%.
    join_condition = Inspection.contractor_organization_id == ContractorOrganization.id
    if filters:
        join_condition = and_(join_condition, *filters)
    ratings_stmt = (
        select(
            ContractorOrganization.id,
            ContractorOrganization.name,
            func.count(Inspection.id),
            func.coalesce(func.sum(Inspection.violations_count), 0),
        )
        .outerjoin(Inspection, join_condition)
        .group_by(ContractorOrganization.id, ContractorOrganization.name)
        .order_by(ContractorOrganization.name)
    )
    rating_rows = (await db.execute(ratings_stmt)).all()
    contractor_ratings = []
    for contractor_id, name, inspections_count, contractor_violations in rating_rows:
        inspections_count = int(inspections_count or 0)
        contractor_violations = int(contractor_violations or 0)
        if inspections_count == 0:
            rating = 0.0
        elif contractor_violations == 0:
            rating = 100.0
        else:
            rating = min(
                100.0,
                round(inspections_count / contractor_violations * 100, 1),
            )
        contractor_ratings.append({
            "id": str(contractor_id),
            "name": name,
            "inspections_count": inspections_count,
            "violations_count": contractor_violations,
            "rating": rating,
        })
    contractor_ratings.sort(key=lambda r: (-r["rating"], r["name"]))

    return {
        "inspections_by_status": status_stats,
        "total_inspections": int(total_inspections or 0),
        "violations_count": int(violations_count or 0),
        "avg_score": round(float(avg_score), 2) if avg_score is not None else 0,
        "contractor_ratings": contractor_ratings,
        "recent_inspections": [
            {
                "id": str(i.id),
                "status": i.status,
                "created_at": str(i.created_at),
                "inspection_no": i.inspection_no,
                "score": i.score,
                "enterprise_id": str(i.enterprise_id),
            }
            for i in recent_inspections
        ],
    }
