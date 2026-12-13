from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from jose import jwt, JWTError
from typing import List, Set
from uuid import UUID
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import selectinload

from src.config import settings
from src.core.token_blacklist import get_blacklist
from src.core.dependencies import get_db
from src.models.user import User, UserRoleEntry
from src.models.organization import Organization

security = HTTPBearer()

async def get_current_user(credentials: HTTPAuthorizationCredentials = Depends(security)):
    try:
        payload = jwt.decode(credentials.credentials, settings.JWT_SECRET, algorithms=[settings.JWT_ALGORITHM])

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

    for role_entry in user.user_roles:
        if role_entry.role == "admin":
            scope_level = "admin"
            organization_id = None
            enterprise_id = None
            department_id = None
            break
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
