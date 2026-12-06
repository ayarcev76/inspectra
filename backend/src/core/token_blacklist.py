"""
In-memory blacklist для JWT токенов.
Работает в single-instance режиме. При рестарте сервера blacklist очищается.

Использует asyncio.TimerHandle для автоматической очистки просрешенных токенов.
"""

import asyncio
import time
from typing import Optional


class TokenBlacklist:
    def __init__(self) -> None:
        self._blacklist: dict[str, float] = {}  # jwt_token -> expire_at timestamp

    def add(self, token: str, expire_at: float) -> None:
        """Добавляет JWT-токен в blacklist.

        Args:
            token: Полный JWT-токен (refresh или access) для блокировки.
            expire_at: Unix timestamp когда токен истекает.
        """
        self._blacklist[token] = expire_at

    def is_blacklisted(self, token: str) -> bool:
        """Проверяет, находится ли JWT-токен в blacklist."""
        return token in self._blacklist

    def remove(self, token: str) -> bool:
        """Удаляет токен из blacklist. Возвращает True если токен был найден."""
        if token in self._blacklist:
            del self._blacklist[token]
            return True
        return False

    def cleanup(self) -> int:
        """Удаляет все истёкшие токены из blacklist. Возвращает количество удалённых."""
        now = time.time()
        expired = [t for t, exp in self._blacklist.items() if exp < now]
        for t in expired:
            del self._blacklist[t]
        return len(expired)

    def get_size(self) -> int:
        """Возвращает текущее количество токенов в blacklist."""
        return len(self._blacklist)


# Глобальный singleton
_blacklist = TokenBlacklist()


def get_blacklist() -> TokenBlacklist:
    """Возвращает глобальный singleton blacklist."""
    return _blacklist


async def periodic_cleanup(interval_seconds: int = 300) -> None:
    """Периодически очищает blacklist от истёкших токенов.

    Запускается автоматически при инициализации приложения.
    """
    while True:
        await asyncio.sleep(interval_seconds)
        removed = _blacklist.cleanup()
        if removed > 0:
            print(f"[TokenBlacklist] Cleaned up {removed} expired tokens")
