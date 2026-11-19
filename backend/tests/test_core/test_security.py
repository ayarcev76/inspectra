import pytest
import sys
import os

# Добавляем путь к backend
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "backend"))

from src.core.security import hash_password, verify_password, create_access_token, create_refresh_token


class TestPasswordHashing:
    """Тесты хеширования паролей."""

    def test_hash_password_returns_string(self):
        hashed = hash_password("test_password")
        assert isinstance(hashed, str)
        assert len(hashed) > 0

    def test_hash_is_deterministic(self):
        hash1 = hash_password("same_password")
        hash2 = hash_password("same_password")
        assert hash1 == hash2

    def test_hashes_are_different(self):
        hash1 = hash_password("password1")
        hash2 = hash_password("password2")
        assert hash1 != hash2

    def test_verify_password_correct(self):
        password = "test_password_123"
        hashed = hash_password(password)
        assert verify_password(password, hashed) is True

    def test_verify_password_incorrect(self):
        hashed = hash_password("correct_password")
        assert verify_password("wrong_password", hashed) is False


class TestTokens:
    """Тесты генерации токенов."""

    def test_create_access_token_returns_string(self):
        token = create_access_token({"sub": "user123", "role": "admin"})
        assert isinstance(token, str)
        assert len(token) > 0

    def test_create_refresh_token_returns_string(self):
        token = create_refresh_token({"sub": "user123"})
        assert isinstance(token, str)
        assert len(token) > 0

    def test_tokens_are_different(self):
        access = create_access_token({"sub": "user123"})
        refresh = create_refresh_token({"sub": "user123"})
        assert access != refresh
