"""Auth endpoints — используют AuthService."""

from fastapi import APIRouter, Depends, HTTPException, status, Request
from sqlalchemy.ext.asyncio import AsyncSession

from ...core.dependencies import get_db
from ...repositories.user_repo import UserRepository
from ...services.auth_service import AuthService
from ...schemas.auth import LoginRequest, TokenResponse, RefreshRequest, LogoutRequest
from ...core.rate_limiter import login_limiter

router = APIRouter(prefix="/auth")


def get_auth_service(db: AsyncSession) -> AuthService:
    return AuthService(UserRepository(db))


@router.post("/login", response_model=TokenResponse)
async def login(request: Request, body: LoginRequest, db: AsyncSession = Depends(get_db)):
    """Авторизация пользователя по email и паролю."""
    # Rate limiting по IP
    client_ip = request.client.host if request.client else "unknown"
    if not login_limiter.is_allowed(client_ip):
        retry_after = login_limiter.get_retry_after(client_ip)
        raise HTTPException(
            status_code=429,
            detail={
                "error": "RATE_LIMIT_EXCEEDED",
                "message": "Слишком много попыток входа",
                "retry_after": retry_after,
            },
            headers={"Retry-After": str(retry_after or 300)},
        )

    try:
        result = await get_auth_service(db).login(body.email, body.password)
    except ValueError as e:
        # Сбрасываем лимит при неудачной попытке
        if client_ip in login_limiter._attempts:
            login_limiter._attempts[client_ip] = []
        raise HTTPException(status_code=401, detail=str(e))

    return {
        "access_token": result["access_token"],
        "refresh_token": result["refresh_token"],
        "user": result["user"],
    }


@router.post("/refresh", response_model=TokenResponse)
async def refresh(body: RefreshRequest, db: AsyncSession = Depends(get_db)):
    """Обновление access-токена через refresh-токен."""
    service = get_auth_service(db)
    try:
        result = await service.refresh(body.refresh_token, body.refresh_id)
    except ValueError as e:
        raise HTTPException(status_code=401, detail=str(e))

    return {
        "access_token": result["access_token"],
        "refresh_token": result["refresh_token"],
        "user": result["user"],
    }


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout(body: LogoutRequest, db: AsyncSession = Depends(get_db)):
    """Выход пользователя — инвалидация refresh-токена."""
    service = get_auth_service(db)
    try:
        await service.logout(body.refresh_id)
    except ValueError:
        raise HTTPException(status_code=401, detail="Недействительный refresh-токен")
