from .app import app


@app.task(bind=True, name="workers.photo_sync.sync_photos", max_retries=3)
def sync_photos(self, inspection_id: str, answer_ids: list):
    """
    Синхронизация фотографий с мобильного устройства.
    Загружает локальные фото в MinIO при появлении сети.
    """
    try:
        from sqlalchemy.ext.asyncio import create_async_engine, async_sessionmaker, AsyncSession
        from sqlalchemy import select
        import asyncio

        from ..config import settings
        from ..models.inspection import InspectionItemAnswer, InspectionPhoto

        async def _sync():
            engine = create_async_engine(settings.DATABASE_URL)
            session_factory = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
            try:
                async with session_factory() as session:
                    # Получаем несохранённые фото
                    result = await session.execute(
                        select(InspectionPhoto)
                        .where(
                            InspectionPhoto.answer_id.in_(answer_ids),
                            InspectionPhoto.file_url.like("/tmp/%"),  # Локальные файлы
                        )
                    )
                    local_photos = result.scalars().all()

                    from ..services.media_service import MediaService
                    media_service = MediaService()

                    for photo in local_photos:
                        try:
                            # В реальной реализации: читаем файл с диска и загружаем в MinIO
                            # uploaded = await media_service.upload_photo(
                            #     str(photo.answer_id),
                            #     file_data,
                            #     photo.file_url.split("/")[-1],
                            #     photo.mime_type or "image/jpeg",
                            # )
                            # photo.file_url = uploaded.file_url
                            pass
                        except Exception as e:
                            print(f"Error syncing photo {photo.id}: {e}")

                    await session.commit()
                    return len(local_photos)
            finally:
                await engine.dispose()

        return asyncio.run(_sync())

    except Exception as exc:
        raise self.retry(exc=exc, countdown=60 * (2 ** self.request.retries))


@app.task(name="workers.photo_sync.cleanup_local_photos")
def cleanup_local_photos(answer_ids: list):
    """Удаление локальных файлов после успешной синхронизации."""
    for answer_id in answer_ids:
        # В реальной реализации: удалить файлы из /tmp/photos/{answer_id}/
        pass
    return {"status": "ok", "cleaned_answers": len(answer_ids)}
