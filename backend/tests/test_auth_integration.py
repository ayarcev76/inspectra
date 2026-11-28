"""Integration tests for auth endpoints."""

import pytest
from httpx import AsyncClient, ASGITransport
from sqlalchemy.ext.asyncio import create_async_engine, async_sessionmaker, AsyncSession
from sqlalchemy import text

from src.main import app
from src.config import settings

# Test database URL
TEST_DATABASE_URL = settings.DATABASE_URL.replace(
    "inspectra", "inspectra_test"
).replace("postgresql://", "postgresql+asyncpg://")


@pytest.fixture(scope="session")
def anyio_backend():
    return "asyncio"


@pytest.fixture(scope="session", autouse=True)
async def setup_test_db():
    """Создаём тестовую БД."""
    engine = create_async_engine(TEST_DATABASE_URL, echo=False)

    async with engine.begin() as conn:
        # Создаём базу если не существует
        await conn.execute(text("CREATE DATABASE inspectra_test"))

    await engine.dispose()

    yield

    # Cleanup
    async with engine.begin() as conn:
        # Отключаем все соединения
        await conn.execute(text(
            """
            SELECT pg_terminate_backend(pg_stat_activity.pid)
            FROM pg_stat_activity
            WHERE pg_stat_activity.datname = 'inspectra_test'
            AND pid <> pg_backend_pid()
            """
        ))
        await conn.execute(text("DROP DATABASE inspectra_test"))


@pytest.fixture(scope="function")
async def test_session():
    """Создаём сессию для каждого теста."""
    engine = create_async_engine(TEST_DATABASE_URL.replace("inspectra_test", "inspectra_test"))
    async_session = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)

    async with async_session() as session:
        yield session

    await engine.dispose()


@pytest.fixture
async def test_client():
    """Создаём test-клиент."""
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        yield client


@pytest.fixture
async def admin_user(test_session: AsyncSession):
    """Создаём админа для тестов."""
    from src.core.security import hash_password
    from src.models.user import User, UserRoleEntry

    user = User(
        email="admin@test.com",
        password_hash=hash_password("admin123"),
        full_name="Admin Test",
    )
    test_session.add(user)

    role = UserRoleEntry(user_id=user.id, role="admin")
    test_session.add(role)

    await test_session.commit()
    await test_session.refresh(user)
    return user


@pytest.fixture
async def auth_token(test_client, admin_user):
    """Получаем токен админа."""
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

    async def test_login_wrong_password(self, test_client):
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
        # Сначала логинимся
        login_resp = await test_client.post("/api/v1/auth/login", json={
            "email": "admin@test.com",
            "password": "admin123",
        })
        tokens = login_resp.json()

        # Обновляем
        refresh_resp = await test_client.post("/api/v1/auth/refresh", json={
            "refresh_token": tokens["refresh_token"],
            "refresh_id": tokens["refresh_id"],
        })
        assert refresh_resp.status_code == 200
        new_tokens = refresh_resp.json()
        assert "access_token" in new_tokens
        assert new_tokens["access_token"] != tokens["access_token"]


# ── Logout integration tests ─────────────────────────────────────

class TestLogoutIntegration:
    async def test_logout(self, test_client, admin_user):
        # Логин
        login_resp = await test_client.post("/api/v1/auth/login", json={
            "email": "admin@test.com",
            "password": "admin123",
        })
        tokens = login_resp.json()

        # Логут
        logout_resp = await test_client.post("/api/v1/auth/logout", json={
            "refresh_token": tokens["refresh_token"],
            "refresh_id": tokens["refresh_id"],
        })
        assert logout_resp.status_code == 204
