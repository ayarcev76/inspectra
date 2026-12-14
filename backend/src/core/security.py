import bcrypt
import uuid
from datetime import datetime, timedelta, timezone
from jose import jwt

from ..config import settings

# bcrypt с 12 rounds — стандарт для production
ROUNDS = 12


def hash_password(password: str) -> str:
    """Хеширует пароль с помощью bcrypt.

    Возвращает строку в формате '$2b$12$...' (совместима с passlib).
    """
    password_bytes = password.encode("utf-8")
    salt = bcrypt.gensalt(rounds=ROUNDS)
    hashed = bcrypt.hashpw(password_bytes, salt)
    return hashed.decode("utf-8")


def verify_password(plain: str, hashed: str) -> bool:
    """Проверяет пароль против bcrypt-хеша.

    Обрезает пароль до 72 символов (ограничение bcrypt).
    """
    password_bytes = plain.encode("utf-8")
    hashed_bytes = hashed.encode("utf-8")
    try:
        return bcrypt.checkpw(password_bytes, hashed_bytes)
    except (ValueError, TypeError):
        return False


def _encode_token(data: dict, expires_delta: timedelta, token_type: str) -> str:
    now = datetime.now(timezone.utc)
    to_encode = data.copy()
    to_encode.update({
        "typ": token_type,
        "jti": str(uuid.uuid4()),
        "iat": now,
        "exp": now + expires_delta,
    })
    return jwt.encode(to_encode, settings.JWT_SECRET, algorithm=settings.JWT_ALGORITHM)


def create_access_token(data: dict) -> str:
    return _encode_token(
        data,
        timedelta(minutes=settings.JWT_ACCESS_TOKEN_MINUTES),
        "access",
    )


def create_refresh_token(data: dict) -> str:
    return _encode_token(
        data,
        timedelta(days=settings.JWT_REFRESH_TOKEN_DAYS),
        "refresh",
    )
