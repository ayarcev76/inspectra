from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from uuid import UUID
import time

from ...core.security import verify_password, create_access_token, create_refresh_token, hash_password
from ...core.errors import APIError
from ...core.dependencies import get_db
from ...core.token_blacklist import get_blacklist
from ...models.user import User, UserRoleEntry
from ...schemas.auth import LoginRequest, TokenResponse, RefreshRequest, LogoutRequest

router = APIRouter(prefix="/auth")


@router.post("/login", response_model=TokenResponse)
async def login(body: LoginRequest, db: AsyncSession = Depends(get_db)):
    """Авторизация пользователя по email и паролю."""
    result = await db.execute(select(User).where(User.email == body.email))
    user = result.scalar_one_or_none()

    if not user or not verify_password(body.password, user.password_hash):
        raise APIError("AUTH_INVALID_CREDENTIALS", "Неверный email или пароль", http_status=401)

    if not user.is_active:
        raise APIError("AUTH_USER_INACTIVE", "Аккаунт заблокирован", http_status=403)

    # Получаем все роли пользователя
    roles_result = await db.execute(
        select(UserRoleEntry).where(UserRoleEntry.user_id == user.id)
    )
    roles = roles_result.scalars().all()
    
    # Собираем список всех ролей
    role_list = [r.role for r in roles] if roles else ["inspector"]

    return {
        "access_token": create_access_token({"sub": str(user.id), "roles": role_list}),
        "refresh_token": create_refresh_token({"sub": str(user.id)}),
        "user": {"id": str(user.id), "email": user.email, "full_name": user.full_name, "roles": role_list},
    }


@router.post("/refresh", response_model=TokenResponse)
async def refresh(body: RefreshRequest, db: AsyncSession = Depends(get_db)):
    """Обновление access-токена через refresh-токен."""
    try:
        from jose import jwt
        from ...config import settings
        from ...core.dependencies import async_session_factory

        payload = jwt.decode(
            body.refresh_token,
            settings.JWT_SECRET,
            algorithms=[settings.JWT_ALGORITHM]
        )
        user_id = payload.get("sub")
        if not user_id:
            raise APIError("AUTH_INVALID_TOKEN", "Недействительный refresh-токен", http_status=401)

        result = await db.execute(select(User).where(User.id == UUID(user_id)))
        user = result.scalar_one_or_none()

        if not user or not user.is_active:
            raise APIError("AUTH_INVALID_TOKEN", "Пользователь не найден или заблокирован", http_status=401)

        # Ротация: старый refresh-токен добавляем в blacklist
        blacklist = get_blacklist()
        expire_time = time.time() + 7 * 24 * 3600  # 7 дней
        blacklist.add(body.refresh_token, expire_time)

        # Получаем все роли пользователя
        roles_result = await db.execute(
            select(UserRoleEntry).where(UserRoleEntry.user_id == user.id)
        )
        roles = roles_result.scalars().all()
        role_list = [r.role for r in roles] if roles else ["inspector"]

        return {
            "access_token": create_access_token({"sub": str(user.id), "roles": role_list}),
            "refresh_token": create_refresh_token({"sub": str(user.id)}),
            "user": {"id": str(user.id), "email": user.email, "full_name": user.full_name, "roles": role_list},
        }
    except Exception:
        raise APIError("AUTH_INVALID_TOKEN", "Недействительный refresh-токен", http_status=401)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout(body: LogoutRequest, db: AsyncSession = Depends(get_db)):
    """Выход пользователя — инвалидация refresh-токена."""
    try:
        from jose import jwt
        from ...config import settings

        # Декодируем refresh токен чтобы узнать user_id
        payload = jwt.decode(
            body.refresh_token,
            settings.JWT_SECRET,
            algorithms=[settings.JWT_ALGORITHM]
        )
        user_id = payload.get("sub")
        if not user_id:
            raise APIError("AUTH_INVALID_TOKEN", "Недействительный refresh-токен", http_status=401)

        # Проверяем что пользователь существует
        result = await db.execute(select(User).where(User.id == UUID(user_id)))
        user = result.scalar_one_or_none()
        if not user or not user.is_active:
            raise APIError("AUTH_INVALID_TOKEN", "Пользователь не найден или заблокирован", http_status=401)

        # Добавляем refresh-токен в blacklist
        blacklist = get_blacklist()
        expire_time = time.time() + 7 * 24 * 3600  # 7 дней
        blacklist.add(body.refresh_token, expire_time)

    except APIError:
        raise
    except Exception:
        raise APIError("AUTH_INVALID_TOKEN", "Недействительный refresh-токен", http_status=401)
