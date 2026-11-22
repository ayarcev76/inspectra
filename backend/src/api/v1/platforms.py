from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import Any, List
from uuid import UUID

from ...core.dependencies import get_db
from ...api.deps import get_current_user
from ...models.inspection import Enterprise, SubDepartment
from ...schemas.inspection import (
    EnterpriseCreate, EnterpriseUpdate, EnterpriseOut,
    SubDepartmentCreate, SubDepartmentUpdate, SubDepartmentOut,
)

router = APIRouter(prefix="/platforms")


@router.get("/enterprises/", response_model=List[EnterpriseOut])
async def list_enterprises(
    active_only: bool = True,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Список предприятий (дерево)."""
    stmt = select(Enterprise).order_by(Enterprise.name)
    if active_only:
        stmt = stmt.where(Enterprise.is_active == True)

    result = await db.execute(stmt)
    enterprises = result.scalars().all()
    return enterprises


@router.get("/enterprises/{enterprise_id}", response_model=EnterpriseOut)
async def get_enterprise(
    enterprise_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Получить предприятие по ID."""
    enterprise = await db.get(Enterprise, UUID(enterprise_id))
    if not enterprise:
        raise HTTPException(status_code=404, detail="Предприятие не найдено")
    return enterprise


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


@router.put("/enterprises/{enterprise_id}", response_model=EnterpriseOut)
async def update_enterprise(
    enterprise_id: str,
    body: EnterpriseUpdate,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Обновить предприятие."""
    enterprise = await db.get(Enterprise, UUID(enterprise_id))
    if not enterprise:
        raise HTTPException(status_code=404, detail="Предприятие не найдено")

    for field, value in body.model_dump(exclude_none=True).items():
        setattr(enterprise, field, value)

    await db.flush()
    await db.refresh(enterprise)
    return enterprise


@router.get("/departments/", response_model=List[SubDepartmentOut])
async def list_departments(
    enterprise_id: str = None,
    active_only: bool = True,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Список подразделений с фильтром по предприятию."""
    stmt = select(SubDepartment).order_by(SubDepartment.enterprise_id, SubDepartment.order_index)

    if enterprise_id:
        stmt = stmt.where(SubDepartment.enterprise_id == UUID(enterprise_id))
    if active_only:
        stmt = stmt.where(SubDepartment.is_active == True)

    result = await db.execute(stmt)
    return result.scalars().all()


@router.get("/departments/tree", response_model=List[dict])
async def get_departments_tree(
    enterprise_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Получить иерархию подразделений (дерево)."""
    result = await db.execute(
        select(SubDepartment)
        .where(SubDepartment.enterprise_id == UUID(enterprise_id), SubDepartment.parent_id == None)
        .order_by(SubDepartment.order_index)
    )
    root_depts = result.scalars().all()

    tree = []
    for dept in root_depts:
        node = {
            "id": str(dept.id),
            "name": dept.name,
            "order_index": dept.order_index,
            "children": [],
        }
        # Получаем дочерние подразделения
        child_result = await db.execute(
            select(SubDepartment)
            .where(SubDepartment.parent_id == dept.id)
            .order_by(SubDepartment.order_index)
        )
        for child in child_result.scalars().all():
            node["children"].append({
                "id": str(child.id),
                "name": child.name,
                "order_index": child.order_index,
            })
        tree.append(node)

    return tree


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
