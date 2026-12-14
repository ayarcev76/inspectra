"""Smoke-тесты ключевых API-эндпоинтов Inspectra."""
import pytest
import sys
import os

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from fastapi.testclient import TestClient
from sqlalchemy.ext.asyncio import async_sessionmaker
from src.main import app
from src.models.user import User, UserRoleEntry
from src.core.security import hash_password


client = TestClient(app)


@pytest.fixture(autouse=True)
def seed_test_admin(test_engine):
    """Создаём тестового админа в тестовой БД."""
    import asyncio

    test_email = "test_admin_smoke@inspectra.ru"
    test_password = "test123456"

    async def create_admin():
        session_factory = async_sessionmaker(test_engine, expire_on_commit=False)
        async with session_factory() as session:
            from sqlalchemy import select
            result = await session.execute(select(User).where(User.email == test_email))
            existing = result.scalar_one_or_none()
            if existing:
                return test_email  # Уже существует
            user = User(
                email=test_email,
                password_hash=hash_password(test_password),
                full_name="Тестовый Админ",
                is_active=True,
            )
            session.add(user)
            await session.flush()
            role = UserRoleEntry(user_id=user.id, role="admin")
            session.add(role)
            await session.commit()
            return test_email

    email = asyncio.run(create_admin())
    assert email == "test_admin_smoke@inspectra.ru", "Тестовый админ создан"


class TestHealthEndpoint:
    """Smoke-тест health check."""

    def test_health_returns_ok(self):
        response = client.get("/health")
        assert response.status_code == 200
        assert response.json()["status"] == "ok"


class TestAuthEndpoint:
    """Smoke-тест аутентификации."""

    def test_login_with_valid_credentials(self):
        """POST /auth/login с правильным паролем → 200 + JWT."""
        response = client.post(
            "/api/v1/auth/login",
            json={
                "email": "test_admin_smoke@inspectra.ru",
                "password": "test123456",
            },
        )
        assert response.status_code == 200
        data = response.json()
        assert "access_token" in data
        assert "refresh_token" in data
        assert "user" in data
        assert data["user"]["email"] == "test_admin_smoke@inspectra.ru"
        assert "admin" in data["user"]["roles"]

    def test_login_with_invalid_password(self):
        """POST /auth/login с неверным паролем → 401."""
        response = client.post(
            "/api/v1/auth/login",
            json={
                "email": "test_admin_smoke@inspectra.ru",
                "password": "wrong_password",
            },
        )
        assert response.status_code == 401

    def test_login_with_nonexistent_user(self):
        """POST /auth/login несуществующего пользователя → 401."""
        response = client.post(
            "/api/v1/auth/login",
            json={
                "email": "nonexistent@example.com",
                "password": "anypassword",
            },
        )
        assert response.status_code == 401

    def test_login_response_has_jwt_format(self):
        """Токен JWT имеет правильный формат (3 части, разделённые точками)."""
        response = client.post(
            "/api/v1/auth/login",
            json={
                "email": "test_admin_smoke@inspectra.ru",
                "password": "test123456",
            },
        )
        token = response.json()["access_token"]
        parts = token.split(".")
        assert len(parts) == 3, "JWT должен иметь 3 части"


class TestUsersEndpoint:
    """Smoke-тест пользователей (protected routes)."""

    @pytest.fixture
    def admin_token(self):
        """Получаем токен админа."""
        response = client.post(
            "/api/v1/auth/login",
            json={
                "email": "test_admin_smoke@inspectra.ru",
                "password": "test123456",
            },
        )
        return response.json()["access_token"]

    def test_list_users_requires_auth(self):
        """GET /users без токена → 401."""
        response = client.get("/api/v1/users/")
        assert response.status_code == 401

    def test_list_users_with_token(self, admin_token):
        """GET /users с токеном админа → 200."""
        response = client.get(
            "/api/v1/users/",
            headers={"Authorization": f"Bearer {admin_token}"},
        )
        assert response.status_code == 200
        data = response.json()
        assert "total" in data
        assert "items" in data
        assert isinstance(data["items"], list)

    def test_get_user_by_id(self, admin_token):
        """GET /users/{id} с токеном → 200."""
        # Сначала получим список пользователей
        list_response = client.get(
            "/api/v1/users/",
            headers={"Authorization": f"Bearer {admin_token}"},
        )
        items = list_response.json()["items"]
        if items:
            user_id = items[0]["id"]
            response = client.get(
                f"/api/v1/users/{user_id}",
                headers={"Authorization": f"Bearer {admin_token}"},
            )
            assert response.status_code == 200

    def test_get_nonexistent_user(self, admin_token):
        """GET /users/invalid-uuid → 404."""
        response = client.get(
            "/api/v1/users/not-a-uuid",
            headers={"Authorization": f"Bearer {admin_token}"},
        )
        assert response.status_code == 422 or response.status_code == 404


class TestInspectionsEndpoint:
    """Smoke-тест инспекций (protected routes)."""

    @pytest.fixture
    def admin_token(self):
        """Получаем токен админа."""
        response = client.post(
            "/api/v1/auth/login",
            json={
                "email": "test_admin_smoke@inspectra.ru",
                "password": "test123456",
            },
        )
        return response.json()["access_token"]

    def test_list_inspections_requires_auth(self):
        """GET /inspections без токена → 401."""
        response = client.get("/api/v1/inspections/")
        assert response.status_code == 401

    def test_list_inspections_with_token(self, admin_token):
        """GET /inspections с токеном → 200."""
        response = client.get(
            "/api/v1/inspections/",
            headers={"Authorization": f"Bearer {admin_token}"},
        )
        assert response.status_code == 200
        data = response.json()
        assert "total" in data
        assert isinstance(data["items"], list)


class TestChecklistsEndpoint:
    """Smoke-тест чек-листов (protected routes)."""

    @pytest.fixture
    def admin_token(self):
        """Получаем токен админа."""
        response = client.post(
            "/api/v1/auth/login",
            json={
                "email": "test_admin_smoke@inspectra.ru",
                "password": "test123456",
            },
        )
        return response.json()["access_token"]

    def test_list_checklists_requires_auth(self):
        """GET /checklists без токена → 401."""
        response = client.get("/api/v1/checklists/")
        assert response.status_code == 401

    def test_list_checklists_with_token(self, admin_token):
        """GET /checklists с токеном → 200."""
        response = client.get(
            "/api/v1/checklists/",
            headers={"Authorization": f"Bearer {admin_token}"},
        )
        assert response.status_code == 200
        data = response.json()
        assert "total" in data
        assert "items" in data


class TestErrorFormat:
    """Единый формат ошибок: {"error": {code, message, status, details}}."""

    @pytest.fixture
    def admin_token(self):
        response = client.post(
            "/api/v1/auth/login",
            json={
                "email": "test_admin_smoke@inspectra.ru",
                "password": "test123456",
            },
        )
        return response.json()["access_token"]

    def test_missing_token_returns_unified_error(self):
        response = client.get("/api/v1/users/")
        assert response.status_code == 401
        body = response.json()
        assert body["error"]["code"] == "UNAUTHORIZED"
        assert body["error"]["status"] == 401
        assert body["error"]["message"]

    def test_invalid_uuid_returns_validation_error(self, admin_token):
        response = client.get(
            "/api/v1/users/not-a-uuid",
            headers={"Authorization": f"Bearer {admin_token}"},
        )
        assert response.status_code == 422
        assert response.json()["error"]["code"] == "VALIDATION_ERROR"

    def test_not_found_returns_unified_error(self, admin_token):
        response = client.get(
            "/api/v1/users/00000000-0000-0000-0000-000000000000",
            headers={"Authorization": f"Bearer {admin_token}"},
        )
        assert response.status_code == 404
        body = response.json()
        assert body["error"]["code"] == "NOT_FOUND"
        assert body["error"]["status"] == 404
