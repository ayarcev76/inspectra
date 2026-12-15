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


# ── Session revocation tests ─────────────────────────────────────

class TestSessionRevocation:
    async def test_logout_revokes_refresh(self, test_client, auth_token):
        refresh = auth_token["refresh_token"]
        response = await test_client.post("/api/v1/auth/logout", json={"refresh_token": refresh})
        assert response.status_code == 204

        response = await test_client.post("/api/v1/auth/refresh", json={"refresh_token": refresh})
        assert response.status_code == 401

    async def test_logout_revokes_current_access_token(self, test_client, auth_token):
        access = auth_token["access_token"]
        refresh = auth_token["refresh_token"]
        response = await test_client.post(
            "/api/v1/auth/logout",
            json={"refresh_token": refresh},
            headers={"Authorization": f"Bearer {access}"},
        )
        assert response.status_code == 204

        response = await test_client.get(
            "/api/v1/users/me",
            headers={"Authorization": f"Bearer {access}"},
        )
        assert response.status_code == 401

    async def test_access_token_cannot_be_used_as_refresh(self, test_client, auth_token):
        response = await test_client.post(
            "/api/v1/auth/refresh",
            json={"refresh_token": auth_token["access_token"]},
        )
        assert response.status_code == 401

    async def test_refresh_token_cannot_be_used_as_access(self, test_client, auth_token):
        response = await test_client.get(
            "/api/v1/users/me",
            headers={"Authorization": f"Bearer {auth_token['refresh_token']}"},
        )
        assert response.status_code == 401

    async def test_password_change_invalidates_old_tokens(self, test_client, auth_token, admin_user):
        access = auth_token["access_token"]
        refresh = auth_token["refresh_token"]

        response = await test_client.post(
            "/api/v1/users/me/change-password",
            headers={"Authorization": f"Bearer {access}"},
            json={"current_password": "admin123", "new_password": "newpass456"},
        )
        assert response.status_code == 200

        response = await test_client.get(
            "/api/v1/users/me",
            headers={"Authorization": f"Bearer {access}"},
        )
        assert response.status_code == 401

        response = await test_client.post("/api/v1/auth/refresh", json={"refresh_token": refresh})
        assert response.status_code == 401


# ── Password policy / rate limit / biometric flag tests ──────────

class TestAuthPolicy:
    async def test_weak_password_rejected_on_change(self, test_client, auth_token):
        response = await test_client.post(
            "/api/v1/users/me/change-password",
            headers={"Authorization": f"Bearer {auth_token['access_token']}"},
            json={"current_password": "admin123", "new_password": "short1"},
        )
        assert response.status_code == 400

    async def test_common_password_rejected_on_change(self, test_client, auth_token):
        response = await test_client.post(
            "/api/v1/users/me/change-password",
            headers={"Authorization": f"Bearer {auth_token['access_token']}"},
            json={"current_password": "admin123", "new_password": "password123"},
        )
        assert response.status_code == 400

    async def test_registration_weak_password_rejected(self, test_client):
        response = await test_client.post(
            "/api/v1/registration/request",
            json={
                "full_name": "Test User",
                "email": "weak@test.com",
                "password": "123456",
                "password_confirm": "123456",
            },
        )
        assert response.status_code == 400

    async def test_registration_rate_limited(self, test_client):
        payload = {
            "full_name": "Spam User",
            "email": "spam@test.com",
            "password": "Strong12345",
            "password_confirm": "Strong12345",
        }
        # Первые 3 попытки проходят (создаётся заявка, затем 409 на дубль)
        for _ in range(3):
            response = await test_client.post("/api/v1/registration/request", json=payload)
            assert response.status_code in (201, 409)

        response = await test_client.post("/api/v1/registration/request", json=payload)
        assert response.status_code == 429
        assert "Retry-After" in response.headers

    async def test_biometric_login_disabled(self, test_client, monkeypatch):
        from src.config import settings

        monkeypatch.setattr(settings, "BIOMETRIC_ENABLED", False)
        response = await test_client.post(
            "/api/v1/auth/biometric/challenge",
            json={"device_id": "device-1"},
        )
        assert response.status_code == 404


class TestAdminPasswordReset:
    async def test_reset_revokes_sessions_and_sets_new_password(
        self, test_client, auth_token
    ):
        admin_headers = {"Authorization": f"Bearer {auth_token['access_token']}"}

        created = await test_client.post(
            "/api/v1/users/",
            headers=admin_headers,
            json={
                "email": "reset-me@test.com",
                "full_name": "Reset Me",
                "password": "OldPass123",
                "roles": [{"role": "inspector", "scope_level": "department"}],
            },
        )
        assert created.status_code == 201, created.text
        user_id = created.json()["id"]

        old_login = await test_client.post(
            "/api/v1/auth/login",
            json={"email": "reset-me@test.com", "password": "OldPass123"},
        )
        assert old_login.status_code == 200
        old_access = old_login.json()["access_token"]

        reset = await test_client.post(
            f"/api/v1/users/{user_id}/reset-password",
            headers=admin_headers,
        )
        assert reset.status_code == 200, reset.text
        new_password = reset.json()["new_password"]
        assert len(new_password) >= 8

        revoked = await test_client.get(
            "/api/v1/users/me",
            headers={"Authorization": f"Bearer {old_access}"},
        )
        assert revoked.status_code == 401

        old_fails = await test_client.post(
            "/api/v1/auth/login",
            json={"email": "reset-me@test.com", "password": "OldPass123"},
        )
        assert old_fails.status_code == 401

        new_works = await test_client.post(
            "/api/v1/auth/login",
            json={"email": "reset-me@test.com", "password": new_password},
        )
        assert new_works.status_code == 200

    async def test_reset_requires_admin(self, test_client, auth_token):
        admin_headers = {"Authorization": f"Bearer {auth_token['access_token']}"}
        created = await test_client.post(
            "/api/v1/users/",
            headers=admin_headers,
            json={
                "email": "not-admin@test.com",
                "full_name": "Not Admin",
                "password": "OldPass123",
                "roles": [{"role": "inspector", "scope_level": "department"}],
            },
        )
        assert created.status_code == 201, created.text
        user_id = created.json()["id"]

        login = await test_client.post(
            "/api/v1/auth/login",
            json={"email": "not-admin@test.com", "password": "OldPass123"},
        )
        headers = {"Authorization": f"Bearer {login.json()['access_token']}"}
        response = await test_client.post(
            f"/api/v1/users/{user_id}/reset-password", headers=headers
        )
        assert response.status_code == 403
