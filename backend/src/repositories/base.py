from typing import Generic, TypeVar, Optional, List, Tuple, Any
from sqlalchemy import select, func
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import InstrumentedAttribute

T = TypeVar("T")

class BaseRepository(Generic[T]):
    def __init__(self, session: AsyncSession, model_class: type[T]):
        self.session = session
        self.model = model_class

    async def get_by_id(self, id: Any) -> Optional[T]:
        stmt = select(self.model).where(self.model.id == id)
        result = await self.session.execute(stmt)
        return result.scalar_one_or_none()

    async def list(
        self,
        skip: int = 0,
        limit: int = 100,
        filters: Optional[dict] = None,
        order_by: Optional[InstrumentedAttribute] = None,
        order_dir: str = "desc",
    ) -> Tuple[List[T], int]:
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
        
        if order_by:
            if order_dir.lower() == "asc":
                stmt = stmt.order_by(order_by.asc())
            else:
                stmt = stmt.order_by(order_by.desc())
        
        stmt = stmt.offset(skip).limit(limit)
        result = await self.session.execute(stmt)
        items = result.scalars().all()
        
        return list(items), total
