from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from typing import Any

from ...core.dependencies import get_db
from ...api.deps import get_current_user, require_roles
from ...models.checklist_type import ChecklistType
from ...schemas.checklist_type import (
    ChecklistTypeCreate,
    ChecklistTypeUpdate,
    ChecklistTypeOut,
    ChecklistTypeListResponse,
)

router = APIRouter(prefix="/checklist-types")


@router.get("/", response_model=ChecklistTypeListResponse)
async def list_checklist_types(
    skip: int = 0,
    limit: int = 100,
    is_active: bool = None,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Список типов чек-листов."""
    stmt = select(ChecklistType)
    count_stmt = select(func.count()).select_from(ChecklistType)

    if is_active is not None:
        stmt = stmt.where(ChecklistType.is_active == is_active)
        count_stmt = count_stmt.where(ChecklistType.is_active == is_active)

    count_result = await db.execute(count_stmt)
    total = count_result.scalar_one()

    stmt = stmt.offset(skip).limit(limit).order_by(ChecklistType.order_index)
    result = await db.execute(stmt)
    types = result.scalars().all()

    return {"total": total, "skip": skip, "limit": limit, "items": list(types)}


@router.get("/{type_id}", response_model=ChecklistTypeOut)
async def get_checklist_type(
    type_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Получить тип чек-листа по ID."""
    ct = await db.get(ChecklistType, type_id)
    if not ct:
        raise HTTPException(status_code=404, detail="Тип чек-листа не найден")
    return ct


@router.post("/", response_model=ChecklistTypeOut, status_code=201)
async def create_checklist_type(
    body: ChecklistTypeCreate,
    db: AsyncSession = Depends(get_db),
    user=Depends(require_roles("admin")),
):
    """Создать тип чек-листа."""
    # Проверяем уникальность code
    existing = await db.execute(
        select(ChecklistType).where(ChecklistType.code == body.code)
    )
    if existing.scalar_one_or_none():
        raise HTTPException(status_code=400, detail="Тип с таким code уже существует")

    ct = ChecklistType(
        code=body.code,
        name=body.name,
        description=body.description,
        is_active=body.is_active,
        order_index=body.order_index,
    )
    db.add(ct)
    await db.flush()
    await db.refresh(ct)
    return ct


@router.put("/{type_id}", response_model=ChecklistTypeOut)
async def update_checklist_type(
    type_id: str,
    body: ChecklistTypeUpdate,
    db: AsyncSession = Depends(get_db),
    user=Depends(require_roles("admin")),
):
    """Обновить тип чек-листа."""
    ct = await db.get(ChecklistType, type_id)
    if not ct:
        raise HTTPException(status_code=404, detail="Тип чек-листа не найден")

    update_data = body.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(ct, field, value)

    await db.flush()
    await db.refresh(ct)
    return ct


@router.delete("/{type_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_checklist_type(
    type_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(require_roles("admin")),
):
    """Удалить тип чек-листа."""
    ct = await db.get(ChecklistType, type_id)
    if not ct:
        raise HTTPException(status_code=404, detail="Тип чек-листа не найден")

    await db.delete(ct)
    await db.flush()
