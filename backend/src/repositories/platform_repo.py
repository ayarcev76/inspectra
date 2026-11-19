from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from typing import Optional, List, Tuple
from uuid import UUID

from ..models.inspection import Enterprise, SubDepartment


class PlatformRepository:
    """Репозиторий для работы с предприятиями и подразделениями."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def get_by_id(self, id: str) -> Optional[Enterprise]:
        return await self.session.get(Enterprise, UUID(id))

    async def list(self, active_only: bool = True) -> List[Enterprise]:
        stmt = select(Enterprise).order_by(Enterprise.name)
        if active_only:
            stmt = stmt.where(Enterprise.is_active == True)
        result = await self.session.execute(stmt)
        return result.scalars().all()

    async def create(self, name: str, address: str = None) -> Enterprise:
        enterprise = Enterprise(name=name, address=address)
        self.session.add(enterprise)
        await self.session.flush()
        await self.session.refresh(enterprise)
        return enterprise

    async def update(self, id: str, **kwargs) -> Enterprise:
        enterprise = await self.get_by_id(id)
        if not enterprise:
            raise ValueError("Предприятие не найдено")

        for key, value in kwargs.items():
            if hasattr(enterprise, key):
                setattr(enterprise, key, value)

        await self.session.flush()
        await self.session.refresh(enterprise)
        return enterprise

    async def delete(self, id: str):
        enterprise = await self.get_by_id(id)
        if enterprise:
            await self.session.delete(enterprise)

    # === SubDepartments ===

    async def get_by_id(self, id: str) -> Optional[SubDepartment]:
        return await self.session.get(SubDepartment, UUID(id))

    async def list(
        self,
        enterprise_id: str = None,
        active_only: bool = True,
    ) -> List[SubDepartment]:
        stmt = select(SubDepartment).order_by(SubDepartment.enterprise_id, SubDepartment.order_index)

        if enterprise_id:
            stmt = stmt.where(SubDepartment.enterprise_id == UUID(enterprise_id))
        if active_only:
            stmt = stmt.where(SubDepartment.is_active == True)

        result = await self.session.execute(stmt)
        return result.scalars().all()

    async def get_tree(self, enterprise_id: str) -> List[dict]:
        """Получить иерархию подразделений."""
        result = await self.session.execute(
            select(SubDepartment)
            .where(SubDepartment.enterprise_id == UUID(enterprise_id), SubDepartment.parent_id == None)
            .order_by(SubDepartment.order_index)
        )
        root_depts = result.scalars().all()

        tree = []
        for dept in root_depts:
            node = {
                "id": str(dept.id),
                "name": dept.name,
                "order_index": dept.order_index,
                "children": [],
            }
            child_result = await self.session.execute(
                select(SubDepartment)
                .where(SubDepartment.parent_id == dept.id)
                .order_by(SubDepartment.order_index)
            )
            for child in child_result.scalars().all():
                node["children"].append({
                    "id": str(child.id),
                    "name": child.name,
                    "order_index": child.order_index,
                })
            tree.append(node)

        return tree

    async def create(
        self,
        enterprise_id: str,
        name: str,
        order_index: int = 0,
        parent_id: str = None,
    ) -> SubDepartment:
        dept = SubDepartment(
            enterprise_id=UUID(enterprise_id),
            parent_id=UUID(parent_id) if parent_id else None,
            name=name,
            order_index=order_index,
        )
        self.session.add(dept)
        await self.session.flush()
        await self.session.refresh(dept)
        return dept

    async def update(self, id: str, **kwargs) -> SubDepartment:
        dept = await self.get_by_id(id)
        if not dept:
            raise ValueError("Подразделение не найдено")

        for key, value in kwargs.items():
            if hasattr(dept, key):
                setattr(dept, key, value)

        await self.session.flush()
        await self.session.refresh(dept)
        return dept
