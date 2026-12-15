"""Общие фикстуры backend-тестов.

Тесты работают с отдельной БД inspectra_test и не трогают рабочую базу.
Движок создаётся с NullPool: он не держит соединений между вызовами,
поэтому настройку можно выполнять через asyncio.run() и не зависеть
от того, какой event loop использует pytest-asyncio или TestClient.
"""
import asyncio
import os
import sys

import pytest
from httpx import ASGITransport, AsyncClient

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from sqlalchemy import text
from sqlalchemy.ext.asyncio import async_sessionmaker, create_async_engine
from sqlalchemy.pool import NullPool

from src.config import settings
from src.core.dependencies import get_db
from src.main import app
from src.models.base import Base

TEST_DB_NAME = os.environ.get("TEST_DB_NAME", "inspectra_test")


def _url(db_name: str) -> str:
    base = settings.DATABASE_URL.rpartition("/")[0]
    return f"{base}/{db_name}"


@pytest.fixture(scope="session")
def test_engine():
    """Пересоздаёт тестовую БД и схему из моделей один раз за сессию."""
    admin_engine = create_async_engine(
        _url("postgres"),
        isolation_level="AUTOCOMMIT",
        poolclass=NullPool,
    )

    async def _prepare():
        async with admin_engine.connect() as conn:
            await conn.execute(
                text(f'DROP DATABASE IF EXISTS "{TEST_DB_NAME}" WITH (FORCE)')
            )
            await conn.execute(text(f'CREATE DATABASE "{TEST_DB_NAME}"'))
        await admin_engine.dispose()

        engine = create_async_engine(_url(TEST_DB_NAME), poolclass=NullPool)
        async with engine.begin() as conn:
            await conn.run_sync(Base.metadata.create_all)
        return engine

    engine = asyncio.run(_prepare())
    yield engine
    asyncio.run(engine.dispose())


@pytest.fixture(autouse=True)
def _clean_db(test_engine):
    """Чистая БД перед каждым тестом."""
    tables = ", ".join(f'"{name}"' for name in Base.metadata.tables)

    async def _truncate():
        async with test_engine.begin() as conn:
            await conn.execute(text(f"TRUNCATE {tables} CASCADE"))

    asyncio.run(_truncate())
    yield


@pytest.fixture(autouse=True)
def _override_db(test_engine):
    """Подменяет get_db приложения на сессии тестовой БД."""
    session_factory = async_sessionmaker(test_engine, expire_on_commit=False)

    async def _get_db_override():
        async with session_factory() as session:
            try:
                yield session
            except Exception:
                await session.rollback()
                raise
            else:
                await session.commit()

    app.dependency_overrides[get_db] = _get_db_override
    yield
    app.dependency_overrides.pop(get_db, None)


@pytest.fixture(autouse=True)
def _reset_rate_limiters():
    """Счётчики rate limiter живут в памяти процесса — сбрасываем между тестами."""
    from src.core.rate_limiter import (
        login_limiter,
        registration_limiter,
        refresh_limiter,
        biometric_limiter,
    )

    login_limiter.reset()
    registration_limiter.reset()
    refresh_limiter.reset()
    biometric_limiter.reset()
    yield


@pytest.fixture
def client():
    """Синхронный TestClient для smoke-тестов."""
    from fastapi.testclient import TestClient

    with TestClient(app) as test_client:
        yield test_client


@pytest.fixture
async def test_session(test_engine):
    """Асинхронная сессия тестовой БД для наполнения данных."""
    session_factory = async_sessionmaker(test_engine, expire_on_commit=False)
    async with session_factory() as session:
        yield session


@pytest.fixture
async def test_client():
    """Асинхронный HTTP-клиент для интеграционных тестов."""
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as async_client:
        yield async_client
