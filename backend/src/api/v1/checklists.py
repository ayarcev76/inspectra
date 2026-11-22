from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from typing import List, Any
from uuid import UUID

from ...core.dependencies import get_db
from ...api.deps import get_current_user
from ...models.checklist import (
    Checklist, ChecklistSection, ChecklistItem,
    ChecklistNormativeRef, ChecklistItemFlags, ChecklistItemTimeEstimate
)
from ...schemas.checklist import (
    ChecklistCreate, ChecklistUpdate, ChecklistOut, ChecklistListResponse,
    ChecklistSectionCreate, ChecklistSectionOut, ChecklistItemCreate,
    ChecklistItemOut, NormativeRefOut, ItemFlagsOut, TimeEstimateOut,
    NormativeRefCreate, ItemFlagsCreate, TimeEstimateCreate,
)

router = APIRouter(prefix="/checklists")


@router.get("/", response_model=ChecklistListResponse)
async def list_checklists(
    skip: int = 0,
    limit: int = 100,
    is_active: bool = None,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Список чек-листов."""
    stmt = select(Checklist)
    count_stmt = select(func.count()).select_from(Checklist)

    if is_active is not None:
        stmt = stmt.where(Checklist.is_active == is_active)
        count_stmt = count_stmt.where(Checklist.is_active == is_active)

    count_result = await db.execute(count_stmt)
    total = count_result.scalar_one()

    stmt = stmt.offset(skip).limit(limit).order_by(Checklist.name)
    result = await db.execute(stmt)
    checklists = result.scalars().all()

    return {"total": total, "skip": skip, "limit": limit, "items": checklists}


@router.get("/{checklist_id}", response_model=ChecklistOut)
async def get_checklist(
    checklist_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Получить чек-лист по ID вместе с разделами и пунктами."""
    checklist = await db.get(Checklist, UUID(checklist_id))
    if not checklist:
        raise HTTPException(status_code=404, detail="Чек-лист не найден")
    return checklist


@router.post("/", response_model=ChecklistOut, status_code=201)
async def create_checklist(
    body: ChecklistCreate,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Создать чек-лист с разделами и пунктами."""
    checklist = Checklist(
        name=body.name,
        type=body.type,
        enterprise_id=UUID(body.enterprise_id) if body.enterprise_id else None,
    )
    db.add(checklist)
    await db.flush()

    # Создаём разделы и пункты из тела запроса
    if hasattr(body, "sections"):
        for section_data in getattr(body, "sections", []):
            section = ChecklistSection(
                checklist_id=checklist.id,
                name=section_data.name,
                order_index=section_data.order_index,
                description=section_data.description,
            )
            db.add(section)
            await db.flush()

            # Создаём пункты
            for item_data in getattr(section_data, "items", []):
                item = ChecklistItem(
                    section_id=section.id,
                    question=item_data.question,
                    order_index=item_data.order_index,
                    category=item_data.category,
                )
                db.add(item)
                await db.flush()

                # Нормативные ссылки
                if item_data.normative_refs:
                    for ref_data in item_data.normative_refs:
                        ref = ChecklistNormativeRef(
                            item_id=item.id,
                            normative_doc=ref_data.normative_doc,
                            normative_clause=ref_data.normative_clause,
                            normative_text=ref_data.normative_text,
                        )
                        db.add(ref)

                # Флаги
                if item_data.flags:
                    flags = ChecklistItemFlags(
                        item_id=item.id,
                        stop_work=item_data.flags.stop_work,
                        gross_violation=item_data.flags.gross_violation,
                        safety_rule=item_data.flags.safety_rule,
                        photo_required=item_data.flags.photo_required,
                    )
                    db.add(flags)

                # Оценка времени
                if item_data.time_estimate:
                    te = ChecklistItemTimeEstimate(
                        item_id=item.id,
                        estimated_seconds=item_data.time_estimate.estimated_seconds,
                        weight=item_data.time_estimate.weight,
                    )
                    db.add(te)

    await db.refresh(checklist)
    return checklist


@router.put("/{checklist_id}", response_model=ChecklistOut)
async def update_checklist(
    checklist_id: str,
    body: ChecklistUpdate,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Обновить чек-лист."""
    checklist = await db.get(Checklist, UUID(checklist_id))
    if not checklist:
        raise HTTPException(status_code=404, detail="Чек-лист не найден")

    for field, value in body.model_dump(exclude_none=True).items():
        setattr(checklist, field, value)

    await db.flush()
    await db.refresh(checklist)
    return checklist


@router.delete("/{checklist_id}", status_code=204)
async def delete_checklist(
    checklist_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Удалить чек-лист."""
    checklist = await db.get(Checklist, UUID(checklist_id))
    if not checklist:
        raise HTTPException(status_code=404, detail="Чек-лист не найден")
    await db.delete(checklist)


# === Секции ===

@router.post("/{checklist_id}/sections", response_model=ChecklistSectionOut, status_code=201)
async def create_section(
    checklist_id: str,
    body: ChecklistSectionCreate,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Добавить раздел в чек-лист."""
    checklist = await db.get(Checklist, UUID(checklist_id))
    if not checklist:
        raise HTTPException(status_code=404, detail="Чек-лист не найден")

    section = ChecklistSection(
        checklist_id=UUID(checklist_id),
        name=body.name,
        order_index=body.order_index,
        description=body.description,
    )
    db.add(section)
    await db.flush()
    await db.refresh(section)
    return section


# === Пункты ===

@router.post("/sections/{section_id}/items", response_model=ChecklistItemOut, status_code=201)
async def create_item(
    section_id: str,
    body: ChecklistItemCreate,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Добавить пункт в раздел."""
    section = await db.get(ChecklistSection, UUID(section_id))
    if not section:
        raise HTTPException(status_code=404, detail="Раздел не найден")

    item = ChecklistItem(
        section_id=UUID(section_id),
        question=body.question,
        order_index=body.order_index,
        category=body.category,
    )
    db.add(item)
    await db.flush()
    await db.refresh(item)

    # Нормативные ссылки
    if body.normative_refs:
        for ref_data in body.normative_refs:
            ref = ChecklistNormativeRef(
                item_id=item.id,
                normative_doc=ref_data.normative_doc,
                normative_clause=ref_data.normative_clause,
                normative_text=ref_data.normative_text,
            )
            db.add(ref)

    # Флаги
    if body.flags:
        flags = ChecklistItemFlags(
            item_id=item.id,
            stop_work=body.flags.stop_work,
            gross_violation=body.flags.gross_violation,
            safety_rule=body.flags.safety_rule,
            photo_required=body.flags.photo_required,
        )
        db.add(flags)

    # Оценка времени
    if body.time_estimate:
        te = ChecklistItemTimeEstimate(
            item_id=item.id,
            estimated_seconds=body.time_estimate.estimated_seconds,
            weight=body.time_estimate.weight,
        )
        db.add(te)

    await db.flush()
    await db.refresh(item)
    return item
