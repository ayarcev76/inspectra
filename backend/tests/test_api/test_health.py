import pytest
import sys
import os

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "backend"))

from fastapi.testclient import TestClient
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession, async_sessionmaker
from sqlalchemy import event

from src.main import app
from src.core.dependencies import engine, async_session_factory


# Используем тот же engine для тестов
@pytest.fixture(scope="session")
def event_loop():
    import asyncio
    loop = asyncio.new_event_loop()
    yield loop
    loop.close()


@pytest.fixture(scope="session", autouse=True)
def test_client():
    """Создаём тестового клиента."""
    from fastapi.testclient import TestClient
    client = TestClient(app)
    return client


class TestHealthEndpoint:
    """Тесты endpoint'ов."""

    def test_health_check(self, test_client):
        response = test_client.get("/health")
        assert response.status_code == 200
        data = response.json()
        assert data["status"] == "ok"


class TestAPIRoutes:
    """Тесты наличия API маршрутов."""

    def test_docs_exists(self, test_client):
        response = test_client.get("/docs")
        assert response.status_code == 200

    def test_redoc_exists(self, test_client):
        response = test_client.get("/redoc")
        assert response.status_code == 200

    def test_api_v1_root(self, test_client):
        """Проверка что API v1 доступен."""
        # OpenAPI spec
        response = test_client.get("/openapi.json")
        assert response.status_code == 200
        specs = response.json()
        paths = list(specs.get("paths", {}).keys())
        # Проверяем что основные роуты есть
        assert any("/auth/login" in p for p in paths)
        assert any("checklist" in p.lower() for p in paths)
        assert any("inspection" in p.lower() for p in paths)


class TestErrorHandling:
    """Тесты обработки ошибок."""

    def test_404_not_found(self, test_client):
        response = test_client.get("/api/v1/nonexistent")
        assert response.status_code == 404

    def test_invalid_json(self, test_client):
        """POST с невалидными данными возвращает 422."""
        response = test_client.post(
            "/api/v1/auth/login",
            data={"email": "invalid", "password": "short"},
        )
        # FastAPI возвращает 422 Validation Error
        assert response.status_code == 422
