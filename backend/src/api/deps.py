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


async def require_role(required_role: str, credentials: HTTPAuthorizationCredentials = Depends(security)):
    """Проверить, что у пользователя есть необходимая роль."""
    payload = await get_current_user(credentials)
    roles = payload.get("roles", [])
    if not roles or required_role not in roles:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Требуемая роль: {required_role}"
        )
    return payload


async def require_any_role(required_roles: List[str], credentials: HTTPAuthorizationCredentials = Depends(security)):
    """Проверить, что у пользователя есть хотя бы одна из необходимых ролей."""
    payload = await get_current_user(credentials)
    roles = payload.get("roles", [])
    if not roles or not any(r in roles for r in required_roles):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Требуется одна из ролей: {required_roles}"
        )
    return payload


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
    
    scope_level = "admin"
    organization_id = None
    enterprise_id = None
    
    for role_entry in user.user_roles:
        if role_entry.scope_level == "admin":
            scope_level = "admin"
            break
        elif role_entry.scope_level == "organization":
            if scope_level != "admin":
                scope_level = "organization"
                organization_id = role_entry.organization_id
        elif role_entry.scope_level == "enterprise":
            if scope_level not in ("admin", "organization"):
                scope_level = "enterprise"
                enterprise_id = role_entry.enterprise_id
        elif role_entry.scope_level == "department":
            if scope_level not in ("admin", "organization", "enterprise"):
                scope_level = "department"
                enterprise_id = role_entry.enterprise_id
    
    return {
        "user": user,
        "scope_level": scope_level,
        "organization_id": organization_id,
        "enterprise_id": enterprise_id,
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
