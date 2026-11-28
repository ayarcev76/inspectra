from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import Any, List
from uuid import UUID
import asyncio

from ...core.dependencies import get_db
from ...api.deps import get_current_user
from ...models.inspection import InspectionItemAnswer, InspectionPhoto
from ...schemas.media import PhotoUploadRequest, PhotoPresignedRequest
from ...schemas.inspection import PhotoOut
from ...services.media_service import MediaService

router = APIRouter(prefix="/media")


@router.post("/upload", response_model=PhotoOut, status_code=201)
async def upload_photo(
    answer_id: str = Form(...),
    file: UploadFile = File(...),
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Загрузка фото к ответу на пункт чек-листа (MinIO S3)."""
    answer = await db.get(InspectionItemAnswer, UUID(answer_id))
    if not answer:
        raise HTTPException(status_code=404, detail="Ответ не найден")

    # Читаем файл и загружаем в MinIO через MediaService
    file_data = await file.read()
    if not file_data:
        raise HTTPException(status_code=400, detail="Файл пуст")

    media_service = MediaService()
    photo = await asyncio.get_event_loop().run_in_executor(
        None,
        lambda: media_service.upload_photo(
            answer_id=str(answer_id),
            file_data=file_data,
            filename=file.filename or "photo.jpg",
            mime_type=file.content_type or "image/jpeg",
        ),
    )

    db.add(photo)
    await db.flush()
    await db.refresh(photo)
    return photo


@router.get("/presigned", response_model=dict)
async def get_presigned_url(
    body: PhotoPresignedRequest,
    user: Any = Depends(get_current_user),
):
    """Получить presigned URL для загрузки в MinIO."""
    media_service = MediaService()
    result = await asyncio.get_event_loop().run_in_executor(
        None,
        lambda: media_service.get_presigned_upload_url(
            object_name=f"photos/{body.answer_id}/{body.file_name}",
            mime_type=body.mime_type or "image/jpeg",
        ),
    )
    return result


@router.get("/answer/{answer_id}/photos", response_model=List[PhotoOut])
async def get_answer_photos(
    answer_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Получить все фото для ответа."""
    result = await db.execute(
        select(InspectionPhoto).where(InspectionPhoto.answer_id == UUID(answer_id))
    )
    return result.scalars().all()
