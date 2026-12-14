"""Интеграционные тесты эндпоинтов авторизации.

БД и HTTP-клиент приходят из conftest.py (inspectra_test, NullPool).
"""
import pytest

from src.core.security import hash_password
from src.models.user import User, UserRoleEntry


@pytest.fixture
async def admin_user(test_session):
    """Создаём админа в тестовой БД."""
    user = User(
        email="admin@test.com",
        password_hash=hash_password("admin123"),
        full_name="Admin Test",
    )
    test_session.add(user)
    await test_session.flush()
    test_session.add(UserRoleEntry(user_id=user.id, role="admin"))
    await test_session.commit()
    await test_session.refresh(user)
    return user


@pytest.fixture
async def auth_token(test_client, admin_user):
    """Получаем токены админа через реальный логин."""
    response = await test_client.post("/api/v1/auth/login", json={
        "email": "admin@test.com",
        "password": "admin123",
    })
    assert response.status_code == 200
    return response.json()


# ── Login integration tests ──────────────────────────────────────

class TestLoginIntegration:
    async def test_login_success(self, test_client, admin_user):
        response = await test_client.post("/api/v1/auth/login", json={
            "email": "admin@test.com",
            "password": "admin123",
        })
        assert response.status_code == 200
        data = response.json()
        assert "access_token" in data
        assert "refresh_token" in data
        assert data["user"]["email"] == "admin@test.com"

    async def test_login_wrong_password(self, test_client, admin_user):
        response = await test_client.post("/api/v1/auth/login", json={
            "email": "admin@test.com",
            "password": "wrong",
        })
        assert response.status_code == 401

    async def test_login_nonexistent_user(self, test_client):
        response = await test_client.post("/api/v1/auth/login", json={
            "email": "nonexistent@test.com",
            "password": "any",
        })
        assert response.status_code == 401


# ── Rate limiting tests ─────────────────────────────────────────

class TestRateLimiting:
    async def test_rate_limit_exceeded(self, test_client):
        """После 5 неудачных попыток — 429."""
        for i in range(5):
            response = await test_client.post("/api/v1/auth/login", json={
                "email": "nonexistent@test.com",
                "password": "wrong",
            })
            assert response.status_code == 401

        # 6-я попытка должна быть заблокирована
        response = await test_client.post("/api/v1/auth/login", json={
            "email": "nonexistent@test.com",
            "password": "wrong",
        })
        assert response.status_code == 429


# ── Refresh integration tests ────────────────────────────────────

class TestRefreshIntegration:
    async def test_refresh(self, test_client, admin_user):
        login_resp = await test_client.post("/api/v1/auth/login", json={
            "email": "admin@test.com",
            "password": "admin123",
        })
        tokens = login_resp.json()

        refresh_resp = await test_client.post("/api/v1/auth/refresh", json={
            "refresh_token": tokens["refresh_token"],
        })
        assert refresh_resp.status_code == 200
        new_tokens = refresh_resp.json()
        assert "access_token" in new_tokens
        assert new_tokens["access_token"] != tokens["access_token"]


# ── Logout integration tests ─────────────────────────────────────

class TestLogoutIntegration:
    async def test_logout(self, test_client, admin_user):
        login_resp = await test_client.post("/api/v1/auth/login", json={
            "email": "admin@test.com",
            "password": "admin123",
        })
        tokens = login_resp.json()

        logout_resp = await test_client.post("/api/v1/auth/logout", json={
            "refresh_token": tokens["refresh_token"],
        })
        assert logout_resp.status_code == 204
