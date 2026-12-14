import bcrypt
import hashlib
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


def password_fingerprint(password_hash: str) -> str:
    """Отпечаток хеша пароля для claim `pv`.

    Позволяет инвалидировать все выданные токены при смене пароля:
    после обновления password_hash отпечаток в токене перестаёт совпадать.
    """
    return hashlib.sha256(password_hash.encode("utf-8")).hexdigest()[:16]


MIN_PASSWORD_LENGTH = 8
COMMON_PASSWORDS = {
    "password",
    "password123",
    "12345678",
    "123456789",
    "qwerty123",
    "admin123",
    "inspectra",
    "letmein",
    "welcome1",
}


def validate_password_strength(password: str) -> None:
    """Проверить пароль по политике. Бросает ValueError с понятным текстом."""
    if len(password) < MIN_PASSWORD_LENGTH:
        raise ValueError(
            f"Пароль должен содержать минимум {MIN_PASSWORD_LENGTH} символов"
        )
    if password.lower() in COMMON_PASSWORDS:
        raise ValueError("Пароль слишком распространённый, выберите другой")
    if not any(ch.isalpha() for ch in password) or not any(ch.isdigit() for ch in password):
        raise ValueError("Пароль должен содержать буквы и цифры")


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
