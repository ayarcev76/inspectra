from sqlalchemy.ext.asyncio import AsyncSession, create_async_engine, async_sessionmaker
from fastapi import Depends, HTTPException, status, Request

from ..config import settings

engine = create_async_engine(settings.DATABASE_URL, echo=False, pool_pre_ping=True)
async_session_factory = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)


async def get_db() -> AsyncSession:
    """Depends: возвращает сессию БД.

    Commit при успехе, rollback при исключении.
    Если endpoint уже сделал commit, повторный commit — no-op (новая пустая транзакция).
    Ошибки коммита больше не подавляются — выполняется rollback и исключение пробрасывается.
    """
    async with async_session_factory() as db:
        try:
            yield db
        except Exception:
            await db.rollback()
            raise
        else:
            try:
                await db.commit()
            except Exception:
                await db.rollback()
                raise


async def get_session() -> async_sessionmaker:
    """Возвращает фабрику сессий для прямого использования"""
    return async_session_factory
