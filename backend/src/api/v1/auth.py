"""Auth endpoints — используют AuthService."""

from fastapi import APIRouter, Depends, HTTPException, status, Request
from sqlalchemy.ext.asyncio import AsyncSession

from ...core.dependencies import get_db
from ...repositories.user_repo import UserRepository
from ...services.auth_service import AuthService
from ...schemas.auth import (
    LoginRequest,
    TokenResponse,
    RefreshRequest,
    LogoutRequest,
    BiometricRegisterRequest,
    BiometricChallengeRequest,
    BiometricLoginRequest,
)
from ...core.rate_limiter import login_limiter
from ...api.deps import get_current_user, HTTPAuthorizationCredentials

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
        # Неудачная попытка: счётчик уже учтён в is_allowed().
        # НЕ сбрасываем его — иначе защита от брутфорса отключается.
        raise HTTPException(status_code=401, detail=str(e))

    # Успешный вход — сбрасываем счётчик попыток для этого IP
    login_limiter._attempts.pop(client_ip, None)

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
        result = await service.refresh(body.refresh_token)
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
        await service.logout(body.refresh_token)
    except ValueError:
        raise HTTPException(status_code=401, detail="Недействительный refresh-токен")


# ---- Biometric endpoints ----


@router.post("/biometric/register", status_code=status.HTTP_201_CREATED)
async def biometric_register(
    body: BiometricRegisterRequest,
    db: AsyncSession = Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    """Регистрация устройства для биометрической авторизации."""
    service = get_auth_service(db)
    try:
        await service.register_biometric_device(
            body.device_id, body.device_type, current_user["sub"]
        )
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))


@router.post("/biometric/challenge")
async def biometric_challenge(
    body: BiometricChallengeRequest,
    db: AsyncSession = Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    """Получить challenge для биометрической авторизации."""
    service = get_auth_service(db)
    challenge = await service.get_biometric_challenge(body.device_id)
    if challenge is None:
        raise HTTPException(
            status_code=404, detail="Устройство не зарегистрировано"
        )
    return {"challenge": challenge}


@router.post("/biometric/login", response_model=TokenResponse)
async def biometric_login(
    body: BiometricLoginRequest,
    db: AsyncSession = Depends(get_db),
):
    """Биометрическая авторизация — вход по challenge + timestamp."""
    service = get_auth_service(db)
    try:
        result = await service.biometric_login(body.device_id, body.timestamp)
    except ValueError as e:
        raise HTTPException(status_code=429, detail=str(e))

    if result is None:
        raise HTTPException(status_code=401, detail="Неверное устройство или challenge истёк")

    return {
        "access_token": result["access_token"],
        "refresh_token": result["refresh_token"],
        "user": result["user"],
    }
