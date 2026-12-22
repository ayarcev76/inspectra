from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from typing import List
from uuid import UUID

from ...core.dependencies import get_db
from ...models.checklist import Checklist
from ...api.deps import (
    get_current_user,
    get_current_user_with_scope,
    get_current_user_full,
    ensure_org_access,
    ensure_enterprise_access,
    enterprise_scope_condition,
    accessible_organization_ids,
    restricted_department_ids,
)
from ...models.organization import Organization
from ...models.inspection import Enterprise, SubDepartment
from ...schemas.organization import (
    OrganizationCreate, OrganizationUpdate, OrganizationOut,
    OrganizationTreeItem, EnterpriseTreeItem, DepartmentTreeItem,
)
from ...schemas.inspection import EnterpriseCreate, EnterpriseUpdate, SubDepartmentCreate, SubDepartmentUpdate

router = APIRouter(prefix="/organizations")


def _assert_org_access(user, organization_id):
    """Разрешить доступ только администратору или владельцу организации."""
    scope = user.get("scope_level")
    if scope == "admin":
        return
    if scope == "organization" and organization_id is not None and user.get("organization_id") == organization_id:
        return
    raise HTTPException(status_code=403, detail="Доступ запрещён")


# ── Global Enterprises endpoint (for inspection creation) ────────────

@router.get("/enterprises", response_model=List[dict])
async def list_all_enterprises(
    active_only: bool = True,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Список предприятий, доступных пользователю по scope."""
    stmt = select(Enterprise)
    scope_condition = await enterprise_scope_condition(user)
    if scope_condition is not None:
        stmt = stmt.where(scope_condition)
    if active_only:
        stmt = stmt.where(Enterprise.is_active == True)
    stmt = stmt.order_by(Enterprise.name)
    
    result = await db.execute(stmt)
    enterprises = result.scalars().all()
    
    return [
        {
            "id": str(e.id),
            "name": e.name,
            "address": e.address,
            "is_active": e.is_active,
            "organization_id": str(e.organization_id) if e.organization_id else None,
        }
        for e in enterprises
    ]


# ── Organization CRUD ───────────────────────────────────────────────


@router.get("/", response_model=List[OrganizationOut])
async def list_organizations(
    active_only: bool = True,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Список организаций, доступных пользователю (в режиме чтения для не-админов)."""
    stmt = select(Organization).order_by(Organization.name)
    if active_only:
        stmt = stmt.where(Organization.is_active == True)

    allowed_ids = await accessible_organization_ids(db, user)
    if allowed_ids is not None:
        if not allowed_ids:
            return []
        stmt = stmt.where(Organization.id.in_(allowed_ids))

    result = await db.execute(stmt)
    return list(result.scalars().all())


@router.get("/tree", response_model=List[OrganizationTreeItem])
async def get_organizations_tree(
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """
    Получить дерево организаций с предприятиями и подразделениями.

    Админ видит все организации, остальные — только те, где у них есть доступ.
    """
    stmt = (
        select(Organization)
        .where(Organization.is_active == True)
        .order_by(Organization.name)
    )

    allowed_ids = await accessible_organization_ids(db, user)
    if allowed_ids is not None:
        if not allowed_ids:
            return []
        stmt = stmt.where(Organization.id.in_(allowed_ids))
    
    result = await db.execute(stmt)
    organizations = result.scalars().all()
    
    tree = []
    for org in organizations:
        # Загружаем предприятия организации
        ent_result = await db.execute(
            select(Enterprise)
            .where(Enterprise.organization_id == org.id, Enterprise.is_active == True)
            .order_by(Enterprise.name)
        )
        enterprises = ent_result.scalars().all()
        
        ent_items = []
        for ent in enterprises:
            # Загружаем подразделения (только корневые)
            dept_result = await db.execute(
                select(SubDepartment)
                .where(SubDepartment.enterprise_id == ent.id, SubDepartment.parent_id == None, SubDepartment.is_active == True)
                .order_by(SubDepartment.order_index)
            )
            root_depts = dept_result.scalars().all()
            
            children = []
            for dept in root_depts:
                # Загружаем дочерние подразделения
                child_result = await db.execute(
                    select(SubDepartment)
                    .where(SubDepartment.parent_id == dept.id, SubDepartment.is_active == True)
                    .order_by(SubDepartment.order_index)
                )
                sub_children = []
                for child in child_result.scalars().all():
                    sub_children.append(DepartmentTreeItem(
                        id=child.id,
                        name=child.name,
                        parent_id=child.parent_id,
                        is_active=child.is_active,
                        children=[],
                    ))
                children.append(DepartmentTreeItem(
                    id=dept.id,
                    name=dept.name,
                    parent_id=dept.parent_id,
                    is_active=dept.is_active,
                    children=sub_children,
                ))
            
            ent_items.append(EnterpriseTreeItem(
                id=ent.id,
                name=ent.name,
                address=ent.address,
                is_active=ent.is_active,
                departments=children,
            ))
        
        tree.append(OrganizationTreeItem(
            id=org.id,
            name=org.name,
            address=org.address,
            is_active=org.is_active,
            enterprises=ent_items,
        ))
    
    return tree


@router.get("/{organization_id}", response_model=OrganizationOut)
async def get_organization(
    organization_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Получить организацию по ID (чтение в пределах доступного scope)."""
    org = await db.get(Organization, UUID(organization_id))
    if not org:
        raise HTTPException(status_code=404, detail="Организация не найдена")

    await ensure_org_access(db, user, org.id)
    return org


@router.post("/", response_model=OrganizationOut, status_code=201)
async def create_organization(
    body: OrganizationCreate,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_with_scope),
):
    """Создать организацию (только для админа)."""
    if user["scope_level"] != "admin":
        raise HTTPException(status_code=403, detail="Доступно только для администраторов")
    
    # Проверка уникальности имени
    result = await db.execute(
        select(func.count()).select_from(Organization).where(Organization.name == body.name)
    )
    if result.scalar_one() > 0:
        raise HTTPException(status_code=400, detail="Организация с таким именем уже существует")
    
    org = Organization(name=body.name, address=body.address)
    db.add(org)
    await db.flush()
    await db.refresh(org)
    return org


@router.put("/{organization_id}", response_model=OrganizationOut)
async def update_organization(
    organization_id: str,
    body: OrganizationUpdate,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_with_scope),
):
    """Обновить организацию (только для админа)."""
    if user["scope_level"] != "admin":
        raise HTTPException(status_code=403, detail="Доступно только для администраторов")
    
    org = await db.get(Organization, UUID(organization_id))
    if not org:
        raise HTTPException(status_code=404, detail="Организация не найдена")
    
    for field, value in body.model_dump(exclude_none=True).items():
        setattr(org, field, value)
    
    await db.flush()
    await db.refresh(org)
    return org


@router.delete("/{organization_id}", status_code=204)
async def delete_organization(
    organization_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_with_scope),
):
    """Удалить организацию (только для админа)."""
    if user["scope_level"] != "admin":
        raise HTTPException(status_code=403, detail="Доступно только для администраторов")
    
    org = await db.get(Organization, UUID(organization_id))
    if not org:
        raise HTTPException(status_code=404, detail="Организация не найдена")

    # Проверяем всё, на что ссылается организация, и отвечаем понятной ошибкой
    # до попытки удаления (иначе БД бросает ForeignKeyViolation).
    enterprises_count = await db.scalar(
        select(func.count()).select_from(Enterprise).where(Enterprise.organization_id == org.id)
    )
    if enterprises_count:
        raise HTTPException(
            status_code=409,
            detail=(
                f"Нельзя удалить организацию: в ней {enterprises_count} предприятий. "
                "Сначала удалите или перенесите их."
            ),
        )

    checklists_count = await db.scalar(
        select(func.count()).select_from(Checklist).where(Checklist.organization_id == org.id)
    )
    if checklists_count:
        raise HTTPException(
            status_code=409,
            detail=(
                f"Нельзя удалить организацию: на неё ссылаются шаблоны чек-листов "
                f"({checklists_count})."
            ),
        )

    try:
        await db.delete(org)
        await db.commit()
    except IntegrityError:
        await db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Нельзя удалить организацию: есть связанные данные",
        )


# ── Enterprise CRUD ─────────────────────────────────────────────────

@router.get("/{organization_id}/enterprises", response_model=List[dict])
async def list_enterprises(
    organization_id: str,
    active_only: bool = True,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Список предприятий организации."""
    org = await db.get(Organization, UUID(organization_id))
    if not org:
        raise HTTPException(status_code=404, detail="Организация не найдена")

    await ensure_org_access(db, user, org.id)
    
    stmt = select(Enterprise).where(Enterprise.organization_id == UUID(organization_id))
    if active_only:
        stmt = stmt.where(Enterprise.is_active == True)
    stmt = stmt.order_by(Enterprise.name)
    
    result = await db.execute(stmt)
    enterprises = result.scalars().all()
    
    return [
        {
            "id": str(e.id),
            "name": e.name,
            "address": e.address,
            "is_active": e.is_active,
            "organization_id": str(e.organization_id) if e.organization_id else None,
        }
        for e in enterprises
    ]


@router.post("/{organization_id}/enterprises", response_model=dict, status_code=201)
async def create_enterprise(
    organization_id: str,
    body: EnterpriseCreate,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_with_scope),
):
    """Создать предприятие в организации."""
    org = await db.get(Organization, UUID(organization_id))
    if not org:
        raise HTTPException(status_code=404, detail="Организация не найдена")

    _assert_org_access(user, org.id)

    enterprise = Enterprise(
        name=body.name,
        address=body.address,
        organization_id=UUID(organization_id),
    )
    db.add(enterprise)
    await db.flush()
    await db.refresh(enterprise)
    
    return {
        "id": str(enterprise.id),
        "name": enterprise.name,
        "address": enterprise.address,
        "is_active": enterprise.is_active,
        "organization_id": str(enterprise.organization_id) if enterprise.organization_id else None,
    }


@router.put("/enterprises/{enterprise_id}", response_model=dict)
async def update_enterprise(
    enterprise_id: str,
    body: EnterpriseUpdate,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_with_scope),
):
    """Обновить предприятие."""
    enterprise = await db.get(Enterprise, UUID(enterprise_id))
    if not enterprise:
        raise HTTPException(status_code=404, detail="Предприятие не найдено")

    _assert_org_access(user, enterprise.organization_id)

    for field, value in body.model_dump(exclude_none=True).items():
        setattr(enterprise, field, value)
    
    await db.flush()
    await db.refresh(enterprise)
    
    return {
        "id": str(enterprise.id),
        "name": enterprise.name,
        "address": enterprise.address,
        "is_active": enterprise.is_active,
        "organization_id": str(enterprise.organization_id) if enterprise.organization_id else None,
    }


@router.delete("/enterprises/{enterprise_id}", status_code=204)
async def delete_enterprise(
    enterprise_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_with_scope),
):
    """Удалить предприятие."""
    enterprise = await db.get(Enterprise, UUID(enterprise_id))
    if not enterprise:
        raise HTTPException(status_code=404, detail="Предприятие не найдено")

    _assert_org_access(user, enterprise.organization_id)

    # Проверка что нет подразделений
    result = await db.execute(
        select(func.count()).select_from(SubDepartment).where(SubDepartment.enterprise_id == enterprise.id)
    )
    if result.scalar_one() > 0:
        raise HTTPException(status_code=400, detail="Нельзя удалить предприятие с существующими подразделениями")
    
    await db.delete(enterprise)


# ── SubDepartment CRUD ──────────────────────────────────────────────

@router.get("/enterprises/{enterprise_id}/departments", response_model=List[dict])
async def list_departments(
    enterprise_id: str,
    active_only: bool = True,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Список подразделений предприятия."""
    ent = await db.get(Enterprise, UUID(enterprise_id))
    if not ent:
        raise HTTPException(status_code=404, detail="Предприятие не найдено")

    await ensure_enterprise_access(db, user, ent.id)
    
    stmt = select(SubDepartment).where(SubDepartment.enterprise_id == UUID(enterprise_id))
    if active_only:
        stmt = stmt.where(SubDepartment.is_active == True)
    stmt = stmt.order_by(SubDepartment.order_index)
    
    result = await db.execute(stmt)
    departments = result.scalars().all()

    restricted = restricted_department_ids(user)
    if restricted is not None:
        allowed = set(restricted)
        changed = True
        while changed:
            changed = False
            for department in departments:
                if (
                    department.id not in allowed
                    and department.parent_id in allowed
                ):
                    allowed.add(department.id)
                    changed = True
        departments = [d for d in departments if d.id in allowed]

    return [
        {
            "id": str(d.id),
            "name": d.name,
            "enterprise_id": str(d.enterprise_id),
            "parent_id": str(d.parent_id) if d.parent_id else None,
            "order_index": d.order_index,
            "is_active": d.is_active,
        }
        for d in departments
    ]


@router.post("/enterprises/{enterprise_id}/departments", response_model=dict, status_code=201)
async def create_department(
    enterprise_id: str,
    body: SubDepartmentCreate,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Создать подразделение в предприятии."""
    ent = await db.get(Enterprise, UUID(enterprise_id))
    if not ent:
        raise HTTPException(status_code=404, detail="Предприятие не найдено")

    await ensure_enterprise_access(db, user, ent.id, write=True)

    dept = SubDepartment(
        enterprise_id=UUID(enterprise_id),
        parent_id=UUID(body.parent_id) if body.parent_id else None,
        name=body.name,
        order_index=body.order_index,
    )
    db.add(dept)
    await db.flush()
    await db.refresh(dept)
    
    return {
        "id": str(dept.id),
        "name": dept.name,
        "enterprise_id": str(dept.enterprise_id),
        "parent_id": str(dept.parent_id) if dept.parent_id else None,
        "order_index": dept.order_index,
        "is_active": dept.is_active,
    }


@router.put("/departments/{department_id}", response_model=dict)
async def update_department(
    department_id: str,
    body: SubDepartmentUpdate,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_with_scope),
):
    """Обновить подразделение."""
    dept = await db.get(SubDepartment, UUID(department_id))
    if not dept:
        raise HTTPException(status_code=404, detail="Подразделение не найдено")

    ent = await db.get(Enterprise, dept.enterprise_id)
    _assert_org_access(user, ent.organization_id if ent else None)

    for field, value in body.model_dump(exclude_none=True).items():
        setattr(dept, field, value)
    
    await db.flush()
    await db.refresh(dept)
    
    return {
        "id": str(dept.id),
        "name": dept.name,
        "enterprise_id": str(dept.enterprise_id),
        "parent_id": str(dept.parent_id) if dept.parent_id else None,
        "order_index": dept.order_index,
        "is_active": dept.is_active,
    }


@router.delete("/departments/{department_id}", status_code=204)
async def delete_department(
    department_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_with_scope),
):
    """Удалить подразделение."""
    dept = await db.get(SubDepartment, UUID(department_id))
    if not dept:
        raise HTTPException(status_code=404, detail="Подразделение не найдено")

    ent = await db.get(Enterprise, dept.enterprise_id)
    _assert_org_access(user, ent.organization_id if ent else None)

    # Проверка что нет дочерних подразделений
    result = await db.execute(
        select(func.count()).select_from(SubDepartment).where(SubDepartment.parent_id == dept.id)
    )
    if result.scalar_one() > 0:
        raise HTTPException(status_code=400, detail="Нельзя удалить подразделение с дочерними подразделениями")
    
    await db.delete(dept)
