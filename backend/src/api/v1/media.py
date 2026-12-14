import asyncio

from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form, Response
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import Any, List, Optional
from uuid import UUID

from ...core.dependencies import get_db
from ...api.deps import get_current_user
from ...models.inspection import (
    Inspection, InspectionChecklist, InspectionItemAnswer, InspectionPhoto,
)
from ...schemas.media import PhotoPresignedRequest
from ...schemas.inspection import PhotoOut
from ...services.media_service import MediaService

router = APIRouter(prefix="/media")

# Роли с полным доступом к медиа в рамках организации
_FULL_ACCESS_ROLES = {"admin", "coordinator", "scheduler"}


async def _get_inspection_for_answer(db: AsyncSession, answer: InspectionItemAnswer):
    """Найти инспекцию, к которой относится ответ."""
    ic = await db.get(InspectionChecklist, answer.inspection_checklist_id)
    if not ic:
        return None
    return await db.get(Inspection, ic.inspection_id)


def _has_access(user: Any, inspection: Inspection) -> bool:
    """Проверить, что пользователь имеет доступ к инспекции."""
    if inspection is None:
        return False
    roles = user.get("roles", []) if isinstance(user, dict) else []
    if any(r in _FULL_ACCESS_ROLES for r in roles):
        return True
    user_id = user.get("sub") if isinstance(user, dict) else None
    if not user_id:
        return False
    return (
        str(inspection.primary_inspector_id) == str(user_id)
        or (
            inspection.secondary_inspector_id is not None
            and str(inspection.secondary_inspector_id) == str(user_id)
        )
    )


async def _ensure_answer_access(db: AsyncSession, answer: InspectionItemAnswer, user: Any) -> None:
    """Проверить право доступа пользователя к ответу (через инспекцию)."""
    inspection = await _get_inspection_for_answer(db, answer)
    if not _has_access(user, inspection):
        raise HTTPException(status_code=403, detail="Нет доступа к этому ответу")


async def _ensure_photo_access(db: AsyncSession, photo: InspectionPhoto, user: Any) -> None:
    """Проверить право доступа пользователя к фото."""
    answer = await db.get(InspectionItemAnswer, photo.answer_id)
    if not answer:
        raise HTTPException(status_code=404, detail="Ответ не найден")
    await _ensure_answer_access(db, answer, user)


@router.post("/upload", response_model=PhotoOut, status_code=201)
async def upload_photo(
    answer_id: str = Form(...),
    file: UploadFile = File(...),
    latitude: Optional[float] = Form(None),
    longitude: Optional[float] = Form(None),
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Загрузка фото к ответу на пункт чек-листа (MinIO S3).

    Опционально принимает геометку (`latitude`/`longitude`) — мобильное
    приложение передаёт координаты, зафиксированные на момент съёмки.
    """
    answer = await db.get(InspectionItemAnswer, UUID(answer_id))
    if not answer:
        raise HTTPException(status_code=404, detail="Ответ не найден")
    await _ensure_answer_access(db, answer, user)

    # Валидация типа файла
    mime_type = file.content_type or "image/jpeg"
    if not mime_type.startswith("image/"):
        raise HTTPException(status_code=400, detail="Допускаются только изображения")

    # Читаем файл и загружаем в MinIO через MediaService
    file_data = await file.read()
    if not file_data:
        raise HTTPException(status_code=400, detail="Файл пуст")

    media_service = MediaService()

    def _upload():
        return media_service.upload_photo(
            answer_id=str(answer_id),
            file_data=file_data,
            filename=file.filename or "photo.jpg",
            mime_type=mime_type,
        )

    photo = await asyncio.to_thread(_upload)
    photo.latitude = latitude
    photo.longitude = longitude

    db.add(photo)
    await db.flush()
    await db.refresh(photo)
    return photo


@router.post("/presigned", response_model=dict)
async def get_presigned_url(
    body: PhotoPresignedRequest,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Получить presigned URL для загрузки в MinIO (по answer_id)."""
    answer = await db.get(InspectionItemAnswer, UUID(body.answer_id))
    if not answer:
        raise HTTPException(status_code=404, detail="Ответ не найден")
    await _ensure_answer_access(db, answer, user)

    media_service = MediaService()

    def _presigned():
        return media_service.get_presigned_upload_url(
            object_name=f"photos/{body.answer_id}/{body.file_name}",
            mime_type=body.mime_type or "image/jpeg",
        )

    result = await asyncio.to_thread(_presigned)
    return result


@router.get("/answer/{answer_id}/photos", response_model=List[PhotoOut])
async def get_answer_photos(
    answer_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Получить все фото для ответа."""
    answer = await db.get(InspectionItemAnswer, UUID(answer_id))
    if not answer:
        raise HTTPException(status_code=404, detail="Ответ не найден")
    await _ensure_answer_access(db, answer, user)

    result = await db.execute(
        select(InspectionPhoto).where(InspectionPhoto.answer_id == UUID(answer_id))
    )
    return list(result.scalars().all())


@router.get("/{photo_id}/content")
async def get_photo_content(
    photo_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Отдать файл фото через backend (proxy в MinIO).

    Позволяет клиенту получать изображения с JWT-авторизацией, не требуя
    публичного доступа к MinIO или CORS.
    """
    photo = await db.get(InspectionPhoto, UUID(photo_id))
    if not photo:
        raise HTTPException(status_code=404, detail="Фото не найдено")
    await _ensure_photo_access(db, photo, user)

    media_service = MediaService()

    def _download():
        return media_service.download_photo(photo.file_url)

    try:
        data, content_type = await asyncio.to_thread(_download)
    except Exception:
        raise HTTPException(status_code=502, detail="Не удалось получить файл из хранилища")

    return Response(
        content=data,
        media_type=photo.mime_type or content_type or "application/octet-stream",
        headers={
            "Cache-Control": "private, max-age=3600",
            "Content-Disposition": f'inline; filename="{photo.id}"',
        },
    )


@router.delete("/{photo_id}", status_code=204)
async def delete_photo(
    photo_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Удалить фото (запись в БД + объект в MinIO)."""
    photo = await db.get(InspectionPhoto, UUID(photo_id))
    if not photo:
        raise HTTPException(status_code=404, detail="Фото не найдено")
    await _ensure_photo_access(db, photo, user)

    file_url = photo.file_url
    media_service = MediaService()
    await asyncio.to_thread(media_service.delete_photo, file_url)

    await db.delete(photo)
    await db.flush()
