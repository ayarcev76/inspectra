from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from jose import jwt, JWTError
from typing import List

from src.config import settings
from src.core.token_blacklist import get_blacklist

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
