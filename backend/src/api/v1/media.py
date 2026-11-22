from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import Any, List
from uuid import UUID

from ...core.dependencies import get_db
from ...api.deps import get_current_user
from ...models.inspection import InspectionItemAnswer, InspectionPhoto
from ...schemas.media import PhotoUploadRequest, PhotoPresignedRequest
from ...schemas.inspection import PhotoOut

router = APIRouter(prefix="/media")


@router.post("/upload", response_model=PhotoOut, status_code=201)
async def upload_photo(
    answer_id: str = Form(...),
    file: UploadFile = File(...),
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Загрузка фото к ответу на пункт чек-листа."""
    answer = await db.get(InspectionItemAnswer, UUID(answer_id))
    if not answer:
        raise HTTPException(status_code=404, detail="Ответ не найден")

    # Временно сохраняем URL как локальный путь
    # В production здесь будет загрузка в MinIO
    file_url = f"/tmp/photos/{answer.id}/{file.filename}"

    photo = InspectionPhoto(
        answer_id=UUID(answer_id),
        file_url=file_url,
        mime_type=file.content_type,
        file_size=0,  # В реальном коде — размер загруженного файла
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
    # В production здесь будет генерация presigned URL через minio.Client
    return {
        "upload_url": f"https://minio:9000/inspectra/photos/{body.file_name}",
        "file_url": f"/photos/{body.file_name}",
        "fields": {},  # S3 form fields если нужны
    }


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
