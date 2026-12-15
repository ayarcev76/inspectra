"""Simple in-memory rate limiter for auth endpoints."""

import time
from collections import defaultdict
from typing import Optional


class RateLimiter:
    """Простой rate limiter на основе sliding window."""

    def __init__(self, max_attempts: int = 5, window_seconds: int = 300):
        self.max_attempts = max_attempts
        self.window_seconds = window_seconds
        self._attempts: dict[str, list[float]] = defaultdict(list)

    def is_allowed(self, key: str) -> bool:
        """Проверить, можно ли выполнить запрос."""
        now = time.time()
        window_start = now - self.window_seconds

        # Очищаем старые записи
        self._attempts[key] = [
            t for t in self._attempts[key] if t > window_start
        ]

        if len(self._attempts[key]) >= self.max_attempts:
            return False

        self._attempts[key].append(now)
        return True

    def reset(self) -> None:
        """Сбросить все счётчики (используется в тестах)."""
        self._attempts.clear()

    def get_retry_after(self, key: str) -> Optional[int]:
        """Возвращает время до сброса окна (секунды)."""
        if key not in self._attempts or not self._attempts[key]:
            return None

        now = time.time()
        oldest = min(self._attempts[key])
        retry_after = int(oldest + self.window_seconds - now) + 1
        return max(retry_after, 1)


# Глобальный инстанс
login_limiter = RateLimiter(max_attempts=5, window_seconds=300)
registration_limiter = RateLimiter(max_attempts=3, window_seconds=600)
refresh_limiter = RateLimiter(max_attempts=30, window_seconds=60)
biometric_limiter = RateLimiter(max_attempts=10, window_seconds=300)
