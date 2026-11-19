from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import List
from uuid import UUID

from ..models.inspection import InspectionPhoto, InspectionItemAnswer


class PhotoRepository:
    """Репозиторий для работы с фото."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def create(
        self,
        answer_id: str,
        file_url: str,
        file_size: int = None,
        mime_type: str = None,
        latitude: float = None,
        longitude: float = None,
    ) -> InspectionPhoto:
        photo = InspectionPhoto(
            answer_id=UUID(answer_id),
            file_url=file_url,
            file_size=file_size,
            mime_type=mime_type,
            latitude=latitude,
            longitude=longitude,
        )
        self.session.add(photo)
        await self.session.flush()
        await self.session.refresh(photo)
        return photo

    async def list_by_answer(self, answer_id: str) -> List[InspectionPhoto]:
        result = await self.session.execute(
            select(InspectionPhoto)
            .where(InspectionPhoto.answer_id == UUID(answer_id))
            .order_by(InspectionPhoto.created_at)
        )
        return result.scalars().all()

    async def list_by_answers(self, answer_ids: List[str]) -> List[InspectionPhoto]:
        if not answer_ids:
            return []

        result = await self.session.execute(
            select(InspectionPhoto)
            .where(InspectionPhoto.answer_id.in_([UUID(aid) for aid in answer_ids]))
        )
        return result.scalars().all()

    async def delete(self, id: str):
        photo = await self.session.get(InspectionPhoto, UUID(id))
        if photo:
            await self.session.delete(photo)
