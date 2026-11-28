from typing import Generic, TypeVar, Optional, List, Tuple, Any, Dict, Sequence
from sqlalchemy import select, func, update, delete
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import InstrumentedAttribute
from uuid import UUID

T = TypeVar("T")


class BaseRepository(Generic[T]):
    """Базовый репозиторий с общими CRUD-операциями."""

    def __init__(self, session: AsyncSession, model_class: type[T]):
        self.session = session
        self.model = model_class

    async def get_by_id(self, id: Any) -> Optional[T]:
        """Получить запись по ID."""
        return await self.session.get(self.model, id)

    async def get_by_fields(self, **filters) -> Optional[T]:
        """Получить первую запись по условиям."""
        stmt = select(self.model)
        for field, value in filters.items():
            if hasattr(self.model, field) and value is not None:
                stmt = stmt.where(getattr(self.model, field) == value)
        result = await self.session.execute(stmt)
        return result.scalar_one_or_none()

    async def get_with_relations(
        self,
        id: Any,
        *relations: Any,
    ) -> Optional[T]:
        """Получить запись с загруженными связями."""
        from sqlalchemy.orm import selectinload
        stmt = select(self.model).where(self.model.id == id)
        for rel in relations:
            stmt = stmt.options(selectinload(rel))
        result = await self.session.execute(stmt)
        return result.scalar_one_or_none()

    async def list(
        self,
        skip: int = 0,
        limit: int = 100,
        filters: Optional[Dict[str, Any]] = None,
        order_by: Optional[InstrumentedAttribute] = None,
        order_dir: str = "desc",
        *relations: Any,
    ) -> Tuple[List[T], int]:
        """Получить список записей с пагинацией."""
        from sqlalchemy.orm import selectinload

        stmt = select(self.model)
        if filters:
            for field, value in filters.items():
                if hasattr(self.model, field) and value is not None:
                    stmt = stmt.where(getattr(self.model, field) == value)

        count_stmt = select(func.count()).select_from(self.model)
        if filters:
            for field, value in filters.items():
                if hasattr(self.model, field) and value is not None:
                    count_stmt = count_stmt.where(getattr(self.model, field) == value)

        count_result = await self.session.execute(count_stmt)
        total = count_result.scalar_one()

        if relations:
            for rel in relations:
                stmt = stmt.options(selectinload(rel))

        if order_by:
            stmt = stmt.order_by(
                order_by.asc() if order_dir.lower() == "asc" else order_by.desc()
            )

        stmt = stmt.offset(skip).limit(max(limit, 1))
        result = await self.session.execute(stmt)
        items = result.scalars().all()

        return list(items), total

    async def create(self, **data) -> T:
        """Создать новую запись."""
        instance = self.model(**data)
        self.session.add(instance)
        await self.session.flush()
        await self.session.refresh(instance)
        return instance

    async def update(self, id: Any, **data) -> Optional[T]:
        """Обновить запись."""
        instance = await self.get_by_id(id)
        if instance is None:
            return None
        for field, value in data.items():
            if hasattr(instance, field):
                setattr(instance, field, value)
        await self.session.flush()
        await self.session.refresh(instance)
        return instance

    async def delete(self, id: Any) -> bool:
        """Удалить запись."""
        instance = await self.get_by_id(id)
        if instance is None:
            return False
        await self.session.delete(instance)
        return True

    async def count(self, filters: Optional[Dict[str, Any]] = None) -> int:
        """Подсчитать количество записей."""
        stmt = select(func.count()).select_from(self.model)
        if filters:
            for field, value in filters.items():
                if hasattr(self.model, field) and value is not None:
                    stmt = stmt.where(getattr(self.model, field) == value)
        result = await self.session.execute(stmt)
        return result.scalar_one()

    async def exists(self, **filters) -> bool:
        """Проверить существование записи."""
        stmt = select(func.count()).select_from(self.model)
        for field, value in filters.items():
            if hasattr(self.model, field) and value is not None:
                stmt = stmt.where(getattr(self.model, field) == value)
        result = await self.session.execute(stmt)
        return result.scalar_one() > 0
