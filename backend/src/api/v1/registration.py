from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from uuid import UUID
from datetime import datetime

from ...core.security import (
    hash_password,
    verify_password,
    password_fingerprint,
    validate_password_strength,
    create_access_token,
    create_refresh_token,
)
from ...core.rate_limiter import registration_limiter
from ...core.dependencies import get_db
from ...models.user import User, UserRoleEntry
from ...models.registration_request import RegistrationRequest
from ...schemas.registration_request import (
    RegistrationRequestCreate,
    RegistrationRequestOut,
    RegistrationRequestUpdate,
    RegistrationRequestReject,
    RegistrationRequestListResponse,
)
from ...schemas.auth import TokenResponse
from ...core.errors import APIError
from ...services.notification_service import dispatch_event
from ...api.deps import get_current_user
from ...api.v1.users import get_current_user as get_current_user_from_users

router = APIRouter(prefix="/registration")


def _registration_request_to_dict(req: RegistrationRequest) -> dict:
    return {
        "id": str(req.id),
        "full_name": req.full_name,
        "email": req.email,
        "manager_email": req.manager_email,
        "status": req.status,
        "rejected_reason": req.rejected_reason,
        "approved_by_id": str(req.approved_by_id) if req.approved_by_id else None,
        "approved_at": req.approved_at,
        "created_at": req.created_at.isoformat() if req.created_at else None,
        "updated_at": req.updated_at.isoformat() if req.updated_at else None,
    }


async def get_admin_user(
    db: AsyncSession = Depends(get_db),
    credentials=Depends(get_current_user),
):
    """Получение и валидация текущего администратора."""
    user_id = UUID(credentials["sub"])

    user = await db.get(User, user_id)
    if not user:
        raise APIError("AUTH_USER_NOT_FOUND", "Пользователь не найден", http_status=401)

    if not user.is_active:
        raise APIError("AUTH_USER_INACTIVE", "Аккаунт заблокирован", http_status=403)

    roles_result = await db.execute(select(UserRoleEntry).where(UserRoleEntry.user_id == user.id))
    roles = roles_result.scalars().all()
    role_names = [r.role for r in roles]

    if "admin" not in role_names:
        raise APIError("AUTH_FORBIDDEN", "Доступно только для администраторов", http_status=403)

    return user, credentials


# ---------------------------------------------------------------------------
# POST /registration/request — Создать заявку на регистрацию
# ---------------------------------------------------------------------------
@router.post(
    "/request",
    response_model=dict,
    status_code=status.HTTP_201_CREATED,
)
async def create_registration_request(
    body: RegistrationRequestCreate,
    request: Request,
    db: AsyncSession = Depends(get_db),
):
    """Создать заявку на регистрацию от нового пользователя."""
    client_ip = request.client.host if request.client else "unknown"
    limiter_key = f"{client_ip}:{body.email.lower()}"
    if not registration_limiter.is_allowed(limiter_key):
        retry_after = registration_limiter.get_retry_after(limiter_key)
        raise HTTPException(
            status_code=429,
            detail={
                "error": "RATE_LIMIT_EXCEEDED",
                "message": "Слишком много заявок на регистрацию",
                "retry_after": retry_after,
            },
            headers={"Retry-After": str(retry_after or 600)},
        )

    try:
        validate_password_strength(body.password)
    except ValueError as exc:
        raise APIError("REG_WEAK_PASSWORD", str(exc), http_status=400)

    # Проверка что email ещё не используется
    result = await db.execute(select(User).where(User.email == body.email))
    if result.scalar_one_or_none():
        raise APIError("REG_EMAIL_EXISTS", "Пользователь с таким email уже зарегистрирован", http_status=409)

    # Проверка что email ещё не в заявке
    result = await db.execute(
        select(RegistrationRequest).where(
            RegistrationRequest.email == body.email,
            RegistrationRequest.status.in_(["pending", "approved"]),
        )
    )
    if result.scalar_one_or_none():
        raise APIError("REG_REQUEST_EXISTS", "Заявка с таким email уже существует", http_status=409)

    # Создаём заявку
    request_obj = RegistrationRequest(
        full_name=body.full_name,
        email=body.email,
        manager_email=body.manager_email,
        password_hash=hash_password(body.password),
    )
    db.add(request_obj)
    await db.commit()
    await db.refresh(request_obj)

    await dispatch_event(
        db,
        "registration_request_created",
        context={"full_name": request_obj.full_name, "email": request_obj.email},
    )

    return {
        "message": "Заявка успешно создана",
        "request": _registration_request_to_dict(request_obj),
    }


# ---------------------------------------------------------------------------
# GET /registration/requests — Список заявок (админ)
# ---------------------------------------------------------------------------
@router.get(
    "/requests",
    response_model=RegistrationRequestListResponse,
)
async def list_registration_requests(
    skip: int = 0,
    limit: int = 100,
    status_filter: str | None = None,
    db: AsyncSession = Depends(get_db),
    _admin=Depends(get_admin_user),
):
    """Получить список всех заявок на регистрацию (только для админов)."""
    count_stmt = select(func.count()).select_from(RegistrationRequest)
    if status_filter:
        count_stmt = count_stmt.where(RegistrationRequest.status == status_filter)

    count_result = await db.execute(count_stmt)
    total = count_result.scalar_one()

    stmt = (
        select(RegistrationRequest)
        .order_by(RegistrationRequest.created_at.desc())
        .offset(skip)
        .limit(limit)
    )
    if status_filter:
        stmt = stmt.where(RegistrationRequest.status == status_filter)

    result = await db.execute(stmt)
    requests = result.scalars().all()

    return {
        "total": total,
        "skip": skip,
        "limit": limit,
        "items": [_registration_request_to_dict(r) for r in requests],
    }


# ---------------------------------------------------------------------------
# GET /registration/requests/{request_id} — Получить заявку (админ)
# ---------------------------------------------------------------------------
@router.get(
    "/requests/{request_id}",
    response_model=RegistrationRequestOut,
)
async def get_registration_request(
    request_id: str,
    db: AsyncSession = Depends(get_db),
    _admin=Depends(get_admin_user),
):
    """Получить детальную информацию по заявке (только для админов)."""
    req = await db.get(RegistrationRequest, UUID(request_id))
    if not req:
        raise APIError("REG_REQUEST_NOT_FOUND", "Заявка не найдена", http_status=404)

    return req


# ---------------------------------------------------------------------------
# PATCH /registration/requests/{request_id}/approve — Одобрить заявку
# ---------------------------------------------------------------------------
@router.patch(
    "/requests/{request_id}/approve",
    response_model=dict,
)
async def approve_registration_request(
    request_id: str,
    db: AsyncSession = Depends(get_db),
    admin_data=Depends(get_admin_user),
):
    """Одобрить заявку и создать пользователя из данных заявки."""
    admin_user, _ = admin_data
    req = await db.get(RegistrationRequest, UUID(request_id))
    if not req:
        raise APIError("REG_REQUEST_NOT_FOUND", "Заявка не найдена", http_status=404)

    if req.status != "pending":
        raise APIError("REG_REQUEST_BAD_STATUS", f"Заявку нельзя одобрить в статусе '{req.status}'", http_status=400)

    # Создаём пользователя
    user = User(
        email=req.email,
        password_hash=req.password_hash,
        full_name=req.full_name,
        manager_email=req.manager_email,
        is_active=True,
    )
    db.add(user)
    await db.flush()
    await db.refresh(user)

    # Назначаем роль inspector по умолчанию с НЕадминистративным scope.
    # scope 'admin' выдаётся только роли 'admin' — иначе это эскалация привилегий.
    role_entry = UserRoleEntry(
        user_id=user.id,
        role="inspector",
        scope_level="department",
    )
    db.add(role_entry)
    await db.flush()

    # Обновляем заявку и очищаем хеш пароля: после одобрения он хранится только у пользователя.
    req.status = "approved"
    req.approved_by_id = admin_user.id
    req.approved_at = datetime.utcnow()
    req.password_hash = ""

    await db.commit()

    # Автоматически авторизуем нового пользователя
    primary_role = "inspector"
    token_response = {
        "access_token": create_access_token({
            "sub": str(user.id),
            "roles": [primary_role],
            "scope_level": "department",
            "organization_id": None,
            "enterprise_id": None,
            "pv": password_fingerprint(user.password_hash),
        }),
        "refresh_token": create_refresh_token({
            "sub": str(user.id),
            "roles": [primary_role],
            "scope_level": "department",
            "organization_id": None,
            "enterprise_id": None,
            "pv": password_fingerprint(user.password_hash),
        }),
        "user": {
            "id": str(user.id),
            "email": user.email,
            "full_name": user.full_name,
        },
    }

    return {
        "message": "Заявка одобрена, пользователь создан",
        "user": token_response["user"],
        "access_token": token_response["access_token"],
        "refresh_token": token_response["refresh_token"],
    }


# ---------------------------------------------------------------------------
# PATCH /registration/requests/{request_id}/reject — Отклонить заявку
# ---------------------------------------------------------------------------
@router.patch(
    "/requests/{request_id}/reject",
    response_model=dict,
)
async def reject_registration_request(
    request_id: str,
    body: RegistrationRequestReject,
    db: AsyncSession = Depends(get_db),
    _admin=Depends(get_admin_user),
):
    """Отклонить заявку с указанием причины."""
    req = await db.get(RegistrationRequest, UUID(request_id))
    if not req:
        raise APIError("REG_REQUEST_NOT_FOUND", "Заявка не найдена", http_status=404)

    if req.status != "pending":
        raise APIError("REG_REQUEST_BAD_STATUS", f"Заявку нельзя отклонить в статусе '{req.status}'", http_status=400)

    req.status = "rejected"
    req.password_hash = ""
    req.rejected_reason = body.reason

    await db.commit()

    return {"message": "Заявка отклонена"}


# ---------------------------------------------------------------------------
# DELETE /registration/requests/{request_id} — Удалить заявку
# ---------------------------------------------------------------------------
@router.delete(
    "/requests/{request_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def delete_registration_request(
    request_id: str,
    db: AsyncSession = Depends(get_db),
    _admin=Depends(get_admin_user),
):
    """Удалить заявку на регистрацию."""
    req = await db.get(RegistrationRequest, UUID(request_id))
    if not req:
        raise APIError("REG_REQUEST_NOT_FOUND", "Заявка не найдена", http_status=404)

    await db.delete(req)
    await db.commit()
