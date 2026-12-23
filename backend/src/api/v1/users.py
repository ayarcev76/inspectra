import secrets
import string

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from sqlalchemy.orm import selectinload
from typing import List
from uuid import UUID

from ...core.dependencies import get_db
from ...core.constants import UserRole
from ...models.user import User, UserRoleEntry
from ...schemas.user import UserCreate, UserOut, UserUpdate, UserRoleCreate, UserListResponse
from ...api.deps import get_current_user, get_current_user_full, get_current_user_with_scope
from ...api.v1.registration import get_admin_user
from ...core.security import hash_password, verify_password, validate_password_strength

router = APIRouter(prefix="/users")

ALLOWED_ROLES = {role.value for role in UserRole}
MANAGER_SCOPES = {"organization", "enterprise", "department"}


def _uuid_or_none(value) -> UUID | None:
    if not value:
        return None
    try:
        return UUID(str(value))
    except (ValueError, TypeError):
        raise HTTPException(status_code=422, detail="Некорректный идентификатор области видимости")


def _build_role_entry(user_id: UUID, role_data: dict) -> UserRoleEntry:
    """Проверить и собрать запись роли пользователя.

    scope_level='admin' разрешён только роли admin. Руководитель может быть
    привязан к организации, предприятию или подразделению; подрядчик — к
    подрядной организации.
    """
    role_name = role_data.get("role", "inspector")
    if role_name not in ALLOWED_ROLES:
        raise HTTPException(status_code=422, detail=f"Неизвестная роль: {role_name}")

    organization_id = _uuid_or_none(role_data.get("organization_id"))
    enterprise_id = _uuid_or_none(role_data.get("enterprise_id"))
    department_id = _uuid_or_none(role_data.get("department_id"))
    contractor_organization_id = _uuid_or_none(role_data.get("contractor_organization_id"))

    if role_name == "admin":
        scope_level = "admin"
        organization_id = enterprise_id = department_id = contractor_organization_id = None
    elif role_name == "contractor":
        if not contractor_organization_id:
            raise HTTPException(
                status_code=422,
                detail="Для роли «Подрядчик» укажите подрядную организацию",
            )
        scope_level = "organization"
        organization_id = enterprise_id = department_id = None
    else:
        scope_level = role_data.get("scope_level", "department")
        if scope_level not in MANAGER_SCOPES:
            scope_level = "department"
        contractor_organization_id = None
        if scope_level == "organization":
            enterprise_id = department_id = None
        elif scope_level == "enterprise":
            department_id = None

    return UserRoleEntry(
        user_id=user_id,
        role=role_name,
        organization_id=organization_id,
        enterprise_id=enterprise_id,
        department_id=department_id,
        contractor_organization_id=contractor_organization_id,
        scope_level=scope_level,
    )


async def _get_user_with_roles(db: AsyncSession, user_id: UUID) -> User | None:
    """Загрузить пользователя с ролями."""
    result = await db.execute(
        select(User)
        .where(User.id == user_id)
        .options(selectinload(User.user_roles))
    )
    return result.scalar_one_or_none()


def _user_dict(user: User) -> dict:
    return {
        "id": str(user.id),
        "email": user.email,
        "full_name": user.full_name,
        "manager_email": user.manager_email,
        "is_active": user.is_active,
        "last_login": user.last_login.isoformat() if getattr(user, "last_login", None) else None,
        "created_at": user.created_at.isoformat() if user.created_at else None,
        "updated_at": user.updated_at.isoformat() if user.updated_at else None,
        "roles": [r.role for r in (user.user_roles or [])],
        "user_roles": [
            {
                "id": str(r.id),
                "user_id": str(r.user_id),
                "enterprise_id": str(r.enterprise_id) if r.enterprise_id else None,
                "organization_id": str(r.organization_id) if r.organization_id else None,
                "department_id": str(r.department_id) if r.department_id else None,
                "contractor_organization_id": (
                    str(r.contractor_organization_id) if r.contractor_organization_id else None
                ),
                "scope_level": r.scope_level,
                "role": r.role,
                "created_at": r.created_at.isoformat() if r.created_at else None,
            }
            for r in (user.user_roles or [])
        ],
    }


@router.get("/", response_model=UserListResponse)
async def list_users(
    skip: int = 0,
    limit: int = 100,
    db: AsyncSession = Depends(get_db),
    _admin=Depends(get_admin_user),
):
    """Получить список всех пользователей."""
    count_stmt = select(func.count()).select_from(User)
    count_result = await db.execute(count_stmt)
    total = count_result.scalar_one()

    stmt = (
        select(User)
        .options(selectinload(User.user_roles))
        .offset(skip)
        .limit(limit)
        .order_by(User.created_at.desc())
    )
    result = await db.execute(stmt)
    users = result.scalars().all()

    return {
        "total": total,
        "skip": skip,
        "limit": limit,
        "items": [_user_dict(u) for u in users],
    }


# ── Self-service endpoints ──────────────────────────────────────────
# Должны быть объявлены ДО /{user_id}, иначе "me" перехватывается
# динамическим маршрутом и падает на UUID(user_id).

@router.get("/me", response_model=dict)
async def get_my_profile(
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Получить профиль текущего пользователя."""
    return _user_dict(user)


@router.put("/me", response_model=dict)
async def update_my_profile(
    body: UserUpdate,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Обновить свой профиль (ФИО, email, телефон)."""
    # Проверяем, не занят ли email другим пользователем
    if body.email:
        result = await db.execute(
            select(User).where(User.email == body.email, User.id != user.id)
        )
        if result.scalar_one_or_none():
            raise HTTPException(status_code=400, detail="Email уже занят")

    for field, value in body.model_dump(exclude_none=True).items():
        if field not in ("full_name", "email", "manager_email"):
            continue
        setattr(user, field, value)

    await db.commit()
    await db.refresh(user)

    updated_user = await _get_user_with_roles(db, user.id)
    return _user_dict(updated_user)


@router.post("/me/change-password", response_model=dict)
async def change_my_password(
    body: dict,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Сменить пароль текущего пользователя."""
    current_password = body.get("current_password")
    new_password = body.get("new_password")

    if not current_password or not new_password:
        raise HTTPException(status_code=400, detail="Укажите текущий и новый пароль")

    try:
        validate_password_strength(new_password)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))

    if not verify_password(current_password, user.password_hash):
        raise HTTPException(status_code=401, detail="Неверный текущий пароль")

    user.password_hash = hash_password(new_password)
    # Смена пароля отзывает и биометрические устройства пользователя.
    from sqlalchemy import delete
    from ...models.biometric import BiometricDevice

    await db.execute(delete(BiometricDevice).where(BiometricDevice.user_id == user.id))
    await db.commit()

    return {"message": "Пароль успешно изменён"}


@router.get("/{user_id}", response_model=dict)
async def get_user(
    user_id: UUID,
    db: AsyncSession = Depends(get_db),
    _admin=Depends(get_admin_user),
):
    """Получить пользователя по ID."""
    user = await _get_user_with_roles(db, user_id)
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")
    return _user_dict(user)


@router.post("/", response_model=dict, status_code=201)
async def create_user(
    body: UserCreate,
    db: AsyncSession = Depends(get_db),
    admin_data=Depends(get_admin_user),
):
    """Создать нового пользователя (только для админов)."""
    result = await db.execute(select(User).where(User.email == body.email))
    if result.scalar_one_or_none():
        raise HTTPException(status_code=400, detail="Пользователь с таким email уже существует")

    user = User(
        email=body.email,
        password_hash=hash_password(body.password),
        full_name=body.full_name,
        manager_email=body.manager_email,
    )
    db.add(user)
    await db.flush()
    await db.refresh(user)

    # Создаём роли если указаны
    if body.roles:
        for role_data in body.roles:
            db.add(_build_role_entry(user.id, role_data))

    await db.flush()

    # Перезагружаем с ролями (иначе ленивая загрузка user_roles падает в async)
    created_user = await _get_user_with_roles(db, user.id)
    return _user_dict(created_user)


@router.put("/{user_id}", response_model=dict)
async def update_user(
    user_id: UUID,
    body: UserUpdate,
    db: AsyncSession = Depends(get_db),
    admin_data=Depends(get_admin_user),
):
    """Обновить пользователя (только для админов)."""
    user = await _get_user_with_roles(db, user_id)
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")

    new_roles = body.roles if body.roles else None

    if body.email and body.email != user.email:
        result = await db.execute(
            select(User).where(User.email == body.email, User.id != user.id)
        )
        if result.scalar_one_or_none():
            raise HTTPException(status_code=400, detail="Email уже занят")

    for field, value in body.model_dump(exclude_none=True).items():
        if field == "roles":
            continue  # handled separately
        setattr(user, field, value)

    # Обновляем роли — заменяем весь список
    if new_roles is not None:
        # Удаляем старые роли и фиксируем удаление до вставки новых,
        # иначе flush нарушит uq_user_role_enterprise (INSERT идёт раньше DELETE).
        for role_entry in list(user.user_roles):
            await db.delete(role_entry)
        await db.flush()

        # Создаём новые роли
        for role_data in new_roles:
            db.add(_build_role_entry(user.id, role_data))

    await db.flush()

    # Сбрасываем кэш сессии, чтобы вернуть актуальный список ролей
    db.expire_all()

    # Перегрузим пользователя с ролями
    updated_user = await _get_user_with_roles(db, user_id)
    if not updated_user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")

    return _user_dict(updated_user)


@router.post("/{user_id}/reset-password", response_model=dict)
async def reset_user_password(
    user_id: UUID,
    db: AsyncSession = Depends(get_db),
    admin_data=Depends(get_admin_user),
):
    """Сбросить пароль пользователя (только админ).

    Генерирует временный пароль, соответствующий политике, и возвращает его
    один раз. Все существующие сессии пользователя инвалидируются, потому что
    claim ``pv`` зависит от хеша пароля.
    """
    user = await db.get(User, user_id)
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")

    alphabet = string.ascii_letters + string.digits
    while True:
        new_password = "".join(secrets.choice(alphabet) for _ in range(14))
        try:
            validate_password_strength(new_password)
            break
        except ValueError:
            continue

    user.password_hash = hash_password(new_password)
    from sqlalchemy import delete
    from ...models.biometric import BiometricDevice

    await db.execute(delete(BiometricDevice).where(BiometricDevice.user_id == user.id))
    await db.flush()
    return {
        "user_id": str(user.id),
        "email": user.email,
        "new_password": new_password,
    }


@router.delete("/{user_id}", status_code=204)
async def delete_user(
    user_id: UUID,
    db: AsyncSession = Depends(get_db),
    admin_data=Depends(get_admin_user),
):
    """Удалить пользователя (только для админов)."""
    user = await _get_user_with_roles(db, user_id)
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")

    await db.delete(user)

