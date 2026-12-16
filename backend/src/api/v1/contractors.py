from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select, func
from sqlalchemy.ext.asyncio import AsyncSession
from typing import List
from uuid import UUID

from ...core.dependencies import get_db
from ...api.deps import get_current_user_full, is_admin
from ...models.organization import ContractorOrganization
from ...models.inspection import Inspection
from ...schemas.organization import (
    ContractorOrganizationCreate,
    ContractorOrganizationUpdate,
    ContractorOrganizationOut,
)

router = APIRouter(prefix="/contractors")


@router.get("/", response_model=List[ContractorOrganizationOut])
async def list_contractors(
    active_only: bool = True,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Список подрядных организаций (доступен всем авторизованным пользователям)."""
    stmt = select(ContractorOrganization)
    if active_only:
        stmt = stmt.where(ContractorOrganization.is_active == True)
    stmt = stmt.order_by(ContractorOrganization.name)
    result = await db.execute(stmt)
    return list(result.scalars().all())


@router.get("/{contractor_id}", response_model=ContractorOrganizationOut)
async def get_contractor(
    contractor_id: UUID,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    contractor = await db.get(ContractorOrganization, contractor_id)
    if not contractor:
        raise HTTPException(status_code=404, detail="Подрядная организация не найдена")
    return contractor


@router.post("/", response_model=ContractorOrganizationOut, status_code=201)
async def create_contractor(
    body: ContractorOrganizationCreate,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Добавить подрядную организацию.

    Доступно любому авторизованному пользователю: инспектор может добавить
    организацию прямо из формы создания инспекции.
    """
    name = (body.name or "").strip()
    if not name:
        raise HTTPException(status_code=422, detail="Укажите название подрядной организации")

    existing = await db.scalar(
        select(func.count())
        .select_from(ContractorOrganization)
        .where(func.lower(ContractorOrganization.name) == name.lower())
    )
    if existing:
        raise HTTPException(
            status_code=409,
            detail="Подрядная организация с таким названием уже существует",
        )

    contractor = ContractorOrganization(
        name=name,
        address=(body.address or "").strip() or None,
        inn=(body.inn or "").strip() or None,
        responsible_person=(body.responsible_person or "").strip() or None,
        phone=(body.phone or "").strip() or None,
        email=(body.email or "").strip() or None,
    )
    db.add(contractor)
    await db.flush()
    await db.refresh(contractor)
    return contractor


@router.put("/{contractor_id}", response_model=ContractorOrganizationOut)
async def update_contractor(
    contractor_id: UUID,
    body: ContractorOrganizationUpdate,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Редактировать подрядную организацию (только администратор)."""
    if not is_admin(user):
        raise HTTPException(status_code=403, detail="Доступно только администраторам")

    contractor = await db.get(ContractorOrganization, contractor_id)
    if not contractor:
        raise HTTPException(status_code=404, detail="Подрядная организация не найдена")

    data = body.model_dump(exclude_none=True)
    if "name" in data:
        name = (data["name"] or "").strip()
        if not name:
            raise HTTPException(status_code=422, detail="Укажите название подрядной организации")
        duplicate = await db.scalar(
            select(func.count())
            .select_from(ContractorOrganization)
            .where(
                func.lower(ContractorOrganization.name) == name.lower(),
                ContractorOrganization.id != contractor.id,
            )
        )
        if duplicate:
            raise HTTPException(
                status_code=409,
                detail="Подрядная организация с таким названием уже существует",
            )
        contractor.name = name
    if "address" in data:
        contractor.address = (data["address"] or "").strip() or None
    for field in ("inn", "responsible_person", "phone", "email"):
        if field in data:
            setattr(contractor, field, (data[field] or "").strip() or None)
    if "is_active" in data:
        contractor.is_active = bool(data["is_active"])

    await db.flush()
    await db.refresh(contractor)
    return contractor


@router.delete("/{contractor_id}", status_code=204)
async def delete_contractor(
    contractor_id: UUID,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Удалить подрядную организацию (только администратор)."""
    if not is_admin(user):
        raise HTTPException(status_code=403, detail="Доступно только администраторам")

    contractor = await db.get(ContractorOrganization, contractor_id)
    if not contractor:
        raise HTTPException(status_code=404, detail="Подрядная организация не найдена")

    used_count = await db.scalar(
        select(func.count())
        .select_from(Inspection)
        .where(Inspection.contractor_organization_id == contractor.id)
    )
    if used_count:
        raise HTTPException(
            status_code=409,
            detail=(
                f"Нельзя удалить подрядную организацию: на неё ссылаются инспекции ({used_count}). "
                "Можно деактивировать её вместо удаления."
            ),
        )

    await db.delete(contractor)
    await db.flush()
