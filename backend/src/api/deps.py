from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from jose import jwt, JWTError
from typing import List, Set
from uuid import UUID
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, or_ as sa_or, false as sa_false
from sqlalchemy.orm import selectinload

from src.config import settings
from src.core.token_blacklist import get_blacklist
from src.core.security import password_fingerprint
from src.core.dependencies import get_db
from src.models.user import User, UserRoleEntry
from src.models.organization import Organization

security = HTTPBearer(auto_error=False)

async def get_current_user(credentials: HTTPAuthorizationCredentials | None = Depends(security)):
    if credentials is None:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Not authenticated")
    try:
        payload = jwt.decode(credentials.credentials, settings.JWT_SECRET, algorithms=[settings.JWT_ALGORITHM])

        if payload.get("typ") != "access":
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token type")

        # Проверка blacklist
        blacklist = get_blacklist()
        if blacklist.is_blacklisted(credentials.credentials):
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Token revoked")

        return payload
    except JWTError:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token")


async def get_current_user_full(
    db: AsyncSession = Depends(get_db),
    credentials: HTTPAuthorizationCredentials = Depends(security),
):
    """Получить текущего пользователя с данными из БД."""
    payload = await get_current_user(credentials)
    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token: no user ID")

    result = await db.execute(
        select(User)
        .where(User.id == user_id)
        .options(selectinload(User.user_roles))
    )
    user = result.scalar_one_or_none()
    if not user or not user.is_active:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found or inactive")
    if payload.get("pv") != password_fingerprint(user.password_hash):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Session expired")
    return user


def require_role(required_role: str):
    """Фабрика зависимостей: проверить, что у пользователя есть роль.

    Использование: ``Depends(require_role("admin"))``.
    """
    async def _checker(credentials: HTTPAuthorizationCredentials = Depends(security)):
        payload = await get_current_user(credentials)
        roles = payload.get("roles", [])
        if not roles or required_role not in roles:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Требуемая роль: {required_role}"
            )
        return payload
    return _checker


def require_any_role(required_roles: List[str]):
    """Фабрика зависимостей: проверить наличие хотя бы одной роли.

    Использование: ``Depends(require_any_role(["admin", "coordinator"]))``.
    """
    async def _checker(credentials: HTTPAuthorizationCredentials = Depends(security)):
        payload = await get_current_user(credentials)
        roles = payload.get("roles", [])
        if not roles or not any(r in roles for r in required_roles):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Требуется одна из ролей: {required_roles}"
            )
        return payload
    return _checker


async def get_current_user_with_scope(
    db: AsyncSession = Depends(get_db),
    credentials: HTTPAuthorizationCredentials = Depends(security),
):
    """
    Получить текущего пользователя с определением его scope (уровня видимости).
    
    Возвращает dict с:
    - user: User
    - scope_level: str (admin/organization/enterprise/department)
    - organization_id: UUID | None
    - enterprise_id: UUID | None
    """
    user = await get_current_user_full(db, credentials)

    # Начинаем с минимального уровня и повышаем его по мере проверки ролей.
    # scope_level == "admin" выставляется ТОЛЬКО при наличии роли с именем 'admin'.
    scope_level = None
    organization_id = None
    enterprise_id = None
    department_id = None
    contractor_organization_id = None

    for role_entry in user.user_roles:
        if role_entry.role == "admin":
            scope_level = "admin"
            organization_id = None
            enterprise_id = None
            department_id = None
            contractor_organization_id = None
            break
        if role_entry.role == "contractor":
            if role_entry.contractor_organization_id:
                contractor_organization_id = role_entry.contractor_organization_id
                if scope_level is None:
                    scope_level = "organization"
            continue
        elif role_entry.scope_level == "organization":
            if scope_level not in ("admin", "organization"):
                scope_level = "organization"
                organization_id = role_entry.organization_id
                department_id = None
        elif role_entry.scope_level == "enterprise":
            if scope_level not in ("admin", "organization", "enterprise"):
                scope_level = "enterprise"
                enterprise_id = role_entry.enterprise_id
                department_id = None
        elif role_entry.scope_level == "department":
            if scope_level not in ("admin", "organization", "enterprise", "department"):
                scope_level = "department"
                enterprise_id = role_entry.enterprise_id
                department_id = role_entry.department_id

    if scope_level is None:
        # Нет ролей с известным scope — минимальный уровень доступа
        scope_level = "department"

    return {
        "user": user,
        "scope_level": scope_level,
        "organization_id": organization_id,
        "enterprise_id": enterprise_id,
        "department_id": department_id,
        "contractor_organization_id": contractor_organization_id,
    }


def get_user_organizations(user_roles: list[UserRoleEntry]) -> Set[UUID]:
    """Получить все организации пользователя."""
    orgs = set()
    for role in user_roles:
        if role.scope_level == "organization" and role.organization_id:
            orgs.add(role.organization_id)
        elif role.scope_level == "admin":
            return set()  # admin - special handling
    return orgs


def get_user_enterprises(user_roles: list[UserRoleEntry]) -> Set[UUID]:
    """Получить все предприятия пользователя."""
    enterprises = set()
    for role in user_roles:
        if role.scope_level == "enterprise" and role.enterprise_id:
            enterprises.add(role.enterprise_id)
        elif role.scope_level == "organization" and role.organization_id:
            enterprises.add(role.enterprise_id)  # Will be resolved via FK
    return enterprises


# ── RBAC ────────────────────────────────────────────────────────────

def role_names(user: User) -> Set[str]:
    """Имена ролей пользователя по данным БД."""
    return {r.role for r in (user.user_roles or [])}


def is_admin(user: User) -> bool:
    """admin определяется только ролью admin, а не scope_level."""
    return "admin" in role_names(user)


def is_full_admin(user: User) -> bool:
    """Администратор с уровнем доступа «Все» (scope_level == admin)."""
    return any(
        r.role == "admin" and r.scope_level == "admin"
        for r in (user.user_roles or [])
    )


def user_org_ids(user: User) -> Set[UUID]:
    """Организации из ролей руководителя уровня «Организация»."""
    return {
        r.organization_id
        for r in (user.user_roles or [])
        if r.organization_id
        and r.role != "contractor"
        and r.scope_level == "organization"
    }


def user_enterprise_ids(user: User) -> Set[UUID]:
    """Предприятия из ролей уровня «Предприятие»/«Подразделение»."""
    return {
        r.enterprise_id
        for r in (user.user_roles or [])
        if r.enterprise_id
        and r.role != "contractor"
        and r.scope_level in ("enterprise", "department")
    }


def user_department_ids(user: User) -> Set[UUID]:
    """Подразделения из ролей уровня «Подразделение»."""
    return {
        r.department_id
        for r in (user.user_roles or [])
        if r.department_id
        and r.role != "contractor"
        and r.scope_level == "department"
    }


def user_contractor_org_ids(user: User) -> Set[UUID]:
    """Подрядные организации пользователя с ролью «Подрядчик»."""
    return {
        r.contractor_organization_id
        for r in (user.user_roles or [])
        if r.role == "contractor" and r.contractor_organization_id
    }


def _manager_entries(user: User) -> list[UserRoleEntry]:
    return [r for r in (user.user_roles or []) if r.role == "manager"]


def restricted_department_ids(user: User) -> Set[UUID] | None:
    """Подразделения, доступные пользователю по его зоне видимости.

    None — пользователь видит все подразделения доступных ему предприятий
    (администратор, роли уровня организации/предприятия или роль без
    привязки к конкретному подразделению). Иначе — набор id подразделений,
    к которым привязана роль уровня «подразделение».
    """
    if is_admin(user):
        return None
    entries = user.user_roles or []
    if any(
        r.role != "contractor" and r.scope_level in ("organization", "enterprise")
        for r in entries
    ):
        return None
    if any(r.role == "contractor" and r.contractor_organization_id for r in entries):
        return None
    department_ids = {
        r.department_id
        for r in entries
        if r.role != "contractor"
        and r.scope_level == "department"
        and r.department_id
    }
    return department_ids or None


def require_roles(*required: str):
    """Требует одну из ролей; проверяет роли из БД, а не claims токена."""
    allowed = set(required)

    async def _checker(user: User = Depends(get_current_user_full)) -> User:
        if is_admin(user):
            return user
        if not (role_names(user) & allowed):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Недостаточно прав",
            )
        return user

    return _checker


async def ensure_checklist_manage_access(user: User) -> None:
    """Создание и изменение шаблонов чек-листов — только admin."""
    if not is_admin(user):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Управление чек-листами доступно только администратору",
        )


async def _enterprise_org_id(db: AsyncSession, enterprise_id: UUID | None) -> UUID | None:
    if not enterprise_id:
        return None
    from src.models.inspection import Enterprise

    enterprise = await db.get(Enterprise, enterprise_id)
    return enterprise.organization_id if enterprise else None


async def _contractor_related_enterprise_ids(db: AsyncSession, user: User) -> Set[UUID]:
    """Предприятия, по которым у подрядчика есть инспекции."""
    contractor_ids = user_contractor_org_ids(user)
    if not contractor_ids:
        return set()
    from src.models.inspection import Inspection

    result = await db.execute(
        select(Inspection.enterprise_id)
        .where(Inspection.contractor_organization_id.in_(contractor_ids))
        .distinct()
    )
    return {row[0] for row in result.all() if row[0]}


async def _org_ids_of_user_enterprises(db: AsyncSession, user: User) -> Set[UUID]:
    enterprise_ids = user_enterprise_ids(user)
    if not enterprise_ids:
        return set()
    from src.models.inspection import Enterprise

    result = await db.execute(
        select(Enterprise.organization_id).where(
            Enterprise.id.in_(enterprise_ids),
            Enterprise.organization_id.is_not(None),
        )
    )
    return {row[0] for row in result.all()}


async def _enterprise_ids_of_user_orgs(db: AsyncSession, user: User) -> Set[UUID]:
    org_ids = user_org_ids(user)
    if not org_ids:
        return set()
    from src.models.inspection import Enterprise

    result = await db.execute(
        select(Enterprise.id).where(Enterprise.organization_id.in_(org_ids))
    )
    return {row[0] for row in result.all()}


async def ensure_org_access(
    db: AsyncSession, user: User, organization_id: UUID, write: bool = False
) -> None:
    """Доступ к организации: чтение — по scope, запись — только admin."""
    if is_admin(user):
        return
    if write:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Изменение организации доступно только администратору",
        )
    if organization_id in user_org_ids(user):
        return
    if organization_id in await _org_ids_of_user_enterprises(db, user):
        return
    contractor_enterprises = await _contractor_related_enterprise_ids(db, user)
    if contractor_enterprises:
        from src.models.inspection import Enterprise

        result = await db.execute(
            select(Enterprise.organization_id).where(
                Enterprise.id.in_(contractor_enterprises),
                Enterprise.organization_id.is_not(None),
            )
        )
        if organization_id in {row[0] for row in result.all()}:
            return
    raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Нет доступа к организации")


async def ensure_enterprise_access(
    db: AsyncSession, user: User, enterprise_id: UUID, write: bool = False
) -> None:
    """Доступ к предприятию: чтение — по scope, запись — только admin."""
    if is_admin(user):
        return
    if write:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Изменение предприятия доступно только администратору",
        )
    if enterprise_id in user_enterprise_ids(user):
        return
    org_id = await _enterprise_org_id(db, enterprise_id)
    if org_id and org_id in user_org_ids(user):
        return
    if enterprise_id in await _contractor_related_enterprise_ids(db, user):
        return
    raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Нет доступа к предприятию")


async def _manager_can_access_inspection(db: AsyncSession, user: User, inspection) -> bool:
    """Инспекция в зоне видимости руководителя (организация/предприятие/подразделение)."""
    for role in _manager_entries(user):
        if role.scope_level == "organization" and role.organization_id:
            org_id = getattr(inspection, "organization_id", None) or await _enterprise_org_id(
                db, inspection.enterprise_id
            )
            if org_id and org_id == role.organization_id:
                return True
        elif role.scope_level == "enterprise" and role.enterprise_id:
            if inspection.enterprise_id == role.enterprise_id:
                return True
        elif role.scope_level == "department" and role.department_id:
            if inspection.department_id == role.department_id:
                return True
    return False


async def ensure_inspection_access(
    db: AsyncSession, user: User, inspection, write: bool = False
) -> None:
    """Проверка доступа к инспекции по матрице ролей.

    admin — всё; manager — чтение в зоне видимости (организация/предприятие/
    подразделение); contractor — чтение инспекций своей подрядной организации;
    inspector — только свои инспекции (primary/secondary).
    """
    if is_admin(user):
        return

    roles = role_names(user)
    if not roles:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Нет роли для доступа")

    own = user.id in (
        getattr(inspection, "primary_inspector_id", None),
        getattr(inspection, "secondary_inspector_id", None),
    )
    if own:
        return

    if "manager" in roles:
        if write:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Роль руководителя не позволяет изменять инспекцию",
            )
        if await _manager_can_access_inspection(db, user, inspection):
            return

    if "contractor" in roles:
        if write:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Роль подрядчика не позволяет изменять инспекцию",
            )
        if inspection.contractor_organization_id in user_contractor_org_ids(user):
            return

    raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Нет доступа к инспекции")


async def inspection_scope_condition(db: AsyncSession, user: User):
    """SQL-условие для списка инспекций; None — доступны все (admin)."""
    if is_admin(user):
        return None

    from src.models.inspection import Enterprise, Inspection

    roles = role_names(user)
    clauses = []

    if "inspector" in roles:
        clauses.append(
            (Inspection.primary_inspector_id == user.id)
            | (Inspection.secondary_inspector_id == user.id)
        )

    if "manager" in roles:
        for role in _manager_entries(user):
            if role.scope_level == "organization" and role.organization_id:
                clauses.append(
                    sa_or(
                        Inspection.organization_id == role.organization_id,
                        Inspection.enterprise_id.in_(
                            select(Enterprise.id).where(
                                Enterprise.organization_id == role.organization_id
                            )
                        ),
                    )
                )
            elif role.scope_level == "enterprise" and role.enterprise_id:
                clauses.append(Inspection.enterprise_id == role.enterprise_id)
            elif role.scope_level == "department" and role.department_id:
                clauses.append(Inspection.department_id == role.department_id)

    if "contractor" in roles:
        contractor_ids = user_contractor_org_ids(user)
        if contractor_ids:
            clauses.append(Inspection.contractor_organization_id.in_(contractor_ids))

    if not clauses:
        return sa_false()
    return sa_or(*clauses)


async def enterprise_scope_condition(user: User):
    """SQL-условие для списка предприятий; None — доступны все (admin)."""
    if is_admin(user):
        return None

    from src.models.inspection import Enterprise, Inspection

    clauses = []
    enterprise_ids = user_enterprise_ids(user)
    if enterprise_ids:
        clauses.append(Enterprise.id.in_(enterprise_ids))
    org_ids = user_org_ids(user)
    if org_ids:
        clauses.append(Enterprise.organization_id.in_(org_ids))
    contractor_ids = user_contractor_org_ids(user)
    if contractor_ids:
        clauses.append(
            Enterprise.id.in_(
                select(Inspection.enterprise_id).where(
                    Inspection.contractor_organization_id.in_(contractor_ids)
                )
            )
        )

    if not clauses:
        return sa_false()
    return sa_or(*clauses)


async def accessible_organization_ids(db: AsyncSession, user: User) -> Set[UUID] | None:
    """Организации, доступные пользователю; None — все (admin)."""
    if is_admin(user):
        return None
    ids = set(user_org_ids(user)) | await _org_ids_of_user_enterprises(db, user)
    contractor_enterprises = await _contractor_related_enterprise_ids(db, user)
    if contractor_enterprises:
        from src.models.inspection import Enterprise

        result = await db.execute(
            select(Enterprise.organization_id).where(
                Enterprise.id.in_(contractor_enterprises),
                Enterprise.organization_id.is_not(None),
            )
        )
        ids |= {row[0] for row in result.all()}
    return ids
