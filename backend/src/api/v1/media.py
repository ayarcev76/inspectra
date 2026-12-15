import asyncio
import hashlib
import logging
import uuid
from datetime import datetime, timezone
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form, Response
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession
from typing import List, Optional

from ...config import settings
from ...core.dependencies import get_db
from ...api.deps import get_current_user_full, ensure_inspection_access
from ...models.inspection import (
    Inspection, InspectionChecklist, InspectionItemAnswer, InspectionPhoto,
)
from ...schemas.media import PhotoPresignedRequest
from ...schemas.inspection import PhotoOut
from ...services.media_service import (
    ALLOWED_IMAGE_MIME, MediaService, detect_image_mime, validate_image_bytes,
)
from ...services.tombstone_service import add_tombstone

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/media")

# Доступ к медиа проверяется по данным БД через ensure_inspection_access.


def _parse_uuid(value: str, detail: str = "Некорректный идентификатор") -> UUID:
    try:
        return UUID(value)
    except (ValueError, AttributeError, TypeError):
        raise HTTPException(status_code=422, detail=detail)


async def _get_inspection_for_answer(db: AsyncSession, answer: InspectionItemAnswer):
    """Найти инспекцию, к которой относится ответ."""
    ic = await db.get(InspectionChecklist, answer.inspection_checklist_id)
    if not ic:
        return None
    return await db.get(Inspection, ic.inspection_id)


async def _ensure_answer_access(db: AsyncSession, answer: InspectionItemAnswer, user) -> None:
    """Проверить право доступа пользователя к ответу (через инспекцию)."""
    inspection = await _get_inspection_for_answer(db, answer)
    if inspection is None:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")
    await ensure_inspection_access(db, user, inspection)


async def _ensure_photo_access(db: AsyncSession, photo: InspectionPhoto, user) -> None:
    """Проверить право доступа пользователя к фото."""
    answer = await db.get(InspectionItemAnswer, photo.answer_id)
    if not answer:
        raise HTTPException(status_code=404, detail="Ответ не найден")
    await _ensure_answer_access(db, answer, user)


async def _find_by_checksum(db: AsyncSession, answer_id: UUID, checksum: str):
    result = await db.execute(
        select(InspectionPhoto).where(
            InspectionPhoto.answer_id == answer_id,
            InspectionPhoto.checksum == checksum,
        )
    )
    return result.scalar_one_or_none()


async def _count_answer_photos(db: AsyncSession, answer_id: UUID) -> int:
    result = await db.execute(
        select(func.count())
        .select_from(InspectionPhoto)
        .where(InspectionPhoto.answer_id == answer_id)
    )
    return result.scalar_one()


@router.post("/upload", response_model=PhotoOut, status_code=201)
async def upload_photo(
    answer_id: str = Form(...),
    file: UploadFile = File(...),
    latitude: Optional[float] = Form(None),
    longitude: Optional[float] = Form(None),
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Загрузка фото к ответу на пункт чек-листа (MinIO S3).

    Принимает только JPEG/PNG/WebP: тип определяется по магическим байтам,
    размер ограничен ``MAX_PHOTO_SIZE_MB``, количество фото на ответ —
    ``MAX_PHOTOS_PER_ANSWER``. Повторная загрузка того же файла к тому же
    ответу идемпотентна и возвращает существующую запись.
    """
    answer_uuid = _parse_uuid(answer_id, "Некорректный answer_id")
    answer = await db.get(InspectionItemAnswer, answer_uuid)
    if not answer:
        raise HTTPException(status_code=404, detail="Ответ не найден")
    await _ensure_answer_access(db, answer, user)

    max_bytes = settings.MAX_PHOTO_SIZE_MB * 1024 * 1024
    file_data = await file.read(max_bytes + 1)
    if len(file_data) > max_bytes:
        raise HTTPException(
            status_code=413,
            detail=f"Файл больше {settings.MAX_PHOTO_SIZE_MB} МБ",
        )
    try:
        mime_type = validate_image_bytes(file_data, max_bytes)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))

    declared = (file.content_type or "").split(";")[0].strip().lower()
    if declared and declared not in ALLOWED_IMAGE_MIME:
        raise HTTPException(
            status_code=400,
            detail="Допускаются только изображения JPEG, PNG или WebP",
        )
    if declared and declared != mime_type:
        raise HTTPException(status_code=400, detail="Тип файла не совпадает с его содержимым")

    checksum = hashlib.sha256(file_data).hexdigest()
    existing = await _find_by_checksum(db, answer_uuid, checksum)
    if existing is not None:
        return existing

    if await _count_answer_photos(db, answer_uuid) >= settings.MAX_PHOTOS_PER_ANSWER:
        raise HTTPException(
            status_code=409,
            detail=f"К ответу можно приложить не более {settings.MAX_PHOTOS_PER_ANSWER} фото",
        )

    media_service = MediaService()

    def _upload():
        return media_service.upload_photo(
            answer_id=str(answer_uuid),
            file_data=file_data,
            filename=file.filename or "photo",
            mime_type=mime_type,
        )

    try:
        photo = await asyncio.to_thread(_upload)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))
    except Exception:
        logger.exception("Не удалось загрузить фото в хранилище")
        raise HTTPException(status_code=502, detail="Не удалось сохранить файл")

    photo.latitude = latitude
    photo.longitude = longitude
    photo.checksum = checksum

    db.add(photo)
    try:
        await db.flush()
    except IntegrityError:
        # Параллельная загрузка того же файла: возвращаем уже сохранённую запись.
        await db.rollback()
        existing = await _find_by_checksum(db, answer_uuid, checksum)
        await asyncio.to_thread(media_service.delete_photo, photo.file_url)
        if existing is None:
            raise HTTPException(status_code=409, detail="Не удалось сохранить фото, повторите попытку")
        return existing
    except Exception:
        await db.rollback()
        await asyncio.to_thread(media_service.delete_photo, photo.file_url)
        raise

    await db.refresh(photo)
    inspection = await _get_inspection_for_answer(db, answer)
    if inspection is not None:
        inspection.updated_at = datetime.now(timezone.utc)
    return photo


@router.post("/presigned", response_model=dict)
async def get_presigned_url(
    body: PhotoPresignedRequest,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Получить presigned URL для загрузки в MinIO (по answer_id).

    Предпочтителен ``POST /media/upload``: presigned PUT не позволяет проверить
    магические байты. Здесь проверяются только заявленный MIME и размер.
    """
    answer_uuid = _parse_uuid(body.answer_id, "Некорректный answer_id")
    answer = await db.get(InspectionItemAnswer, answer_uuid)
    if not answer:
        raise HTTPException(status_code=404, detail="Ответ не найден")
    await _ensure_answer_access(db, answer, user)

    mime_type = (body.mime_type or "").split(";")[0].strip().lower()
    if mime_type not in ALLOWED_IMAGE_MIME:
        raise HTTPException(status_code=400, detail="Допускаются только изображения JPEG, PNG или WebP")
    max_bytes = settings.MAX_PHOTO_SIZE_MB * 1024 * 1024
    if body.file_size is not None and (body.file_size <= 0 or body.file_size > max_bytes):
        raise HTTPException(status_code=413, detail=f"Файл больше {settings.MAX_PHOTO_SIZE_MB} МБ")

    if await _count_answer_photos(db, answer_uuid) >= settings.MAX_PHOTOS_PER_ANSWER:
        raise HTTPException(
            status_code=409,
            detail=f"К ответу можно приложить не более {settings.MAX_PHOTOS_PER_ANSWER} фото",
        )

    media_service = MediaService()
    object_name = f"photos/{answer_uuid}/{uuid.uuid4().hex}"

    def _presigned():
        return media_service.get_presigned_upload_url(
            object_name=object_name,
            mime_type=mime_type,
        )

    try:
        return await asyncio.to_thread(_presigned)
    except Exception:
        logger.exception("Не удалось получить presigned URL")
        raise HTTPException(status_code=502, detail="Хранилище недоступно")


@router.get("/answer/{answer_id}/photos", response_model=List[PhotoOut])
async def get_answer_photos(
    answer_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Получить все фото для ответа."""
    answer_uuid = _parse_uuid(answer_id, "Некорректный answer_id")
    answer = await db.get(InspectionItemAnswer, answer_uuid)
    if not answer:
        raise HTTPException(status_code=404, detail="Ответ не найден")
    await _ensure_answer_access(db, answer, user)

    result = await db.execute(
        select(InspectionPhoto).where(InspectionPhoto.answer_id == answer_uuid)
    )
    return list(result.scalars().all())


@router.get("/{photo_id}/content")
async def get_photo_content(
    photo_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Отдать файл фото через backend (proxy в MinIO).

    Позволяет клиенту получать изображения с JWT-авторизацией, не требуя
    публичного доступа к MinIO или CORS. Тип ответа определяется по байтам;
    всё, что не является JPEG/PNG/WebP, отдаётся как вложение.
    """
    photo_uuid = _parse_uuid(photo_id, "Некорректный photo_id")
    photo = await db.get(InspectionPhoto, photo_uuid)
    if not photo:
        raise HTTPException(status_code=404, detail="Фото не найдено")
    await _ensure_photo_access(db, photo, user)

    media_service = MediaService()

    def _download():
        return media_service.download_photo(photo.file_url)

    try:
        data, stored_type = await asyncio.to_thread(_download)
    except Exception:
        raise HTTPException(status_code=502, detail="Не удалось получить файл из хранилища")

    detected = detect_image_mime(data)
    if detected in ALLOWED_IMAGE_MIME:
        media_type = detected
        disposition = f'inline; filename="{photo.id}{ALLOWED_IMAGE_MIME[detected]}"'
    else:
        media_type = "application/octet-stream"
        disposition = f'attachment; filename="{photo.id}.bin"'

    return Response(
        content=data,
        media_type=media_type,
        headers={
            "Cache-Control": "private, max-age=3600",
            "Content-Disposition": disposition,
            "X-Content-Type-Options": "nosniff",
            "Content-Security-Policy": "default-src 'none'; sandbox",
        },
    )


@router.delete("/{photo_id}", status_code=204)
async def delete_photo(
    photo_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Удалить фото (запись в БД + объект в MinIO)."""
    photo_uuid = _parse_uuid(photo_id, "Некорректный photo_id")
    photo = await db.get(InspectionPhoto, photo_uuid)
    if not photo:
        raise HTTPException(status_code=404, detail="Фото не найдено")
    await _ensure_photo_access(db, photo, user)

    file_url = photo.file_url
    answer = await db.get(InspectionItemAnswer, photo.answer_id)
    inspection = await _get_inspection_for_answer(db, answer) if answer else None
    await add_tombstone(
        db,
        "photo",
        str(photo.id),
        inspection=inspection,
        payload={
            "answer_id": str(photo.answer_id),
            "inspection_id": str(inspection.id) if inspection else None,
        },
    )
    await db.delete(photo)
    if inspection is not None:
        inspection.updated_at = datetime.now(timezone.utc)
    await db.flush()

    media_service = MediaService()
    deleted = await asyncio.to_thread(media_service.delete_photo, file_url)
    if not deleted:
        logger.warning("Не удалось удалить объект %s из MinIO (orphan)", file_url)
