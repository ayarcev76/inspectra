from minio import Minio
from minio.error import S3Error
from sqlalchemy.ext.asyncio import AsyncSession
from uuid import UUID

from ..config import settings
from ..models.inspection import InspectionPhoto


class MediaService:
    """Сервис работы с файлами и MinIO."""

    def __init__(self):
        self.client = Minio(
            settings.MINIO_ENDPOINT,
            access_key=settings.MINIO_ACCESS_KEY,
            secret_key=settings.MINIO_SECRET_KEY,
            secure=False,
        )

    async def upload_photo(self, answer_id: str, file_data: bytes, filename: str, mime_type: str) -> InspectionPhoto:
        """Загрузить фото в MinIO."""
        bucket_name = "inspectra"

        # Создаём bucket если не существует
        try:
            if not self.client.bucket_exists(bucket_name):
                self.client.make_bucket(bucket_name)
        except S3Error:
            pass

        # Генерируем уникальное имя файла
        import uuid as uuid_mod
        file_uuid = uuid_mod.uuid4().hex
        object_name = f"photos/{answer_id}/{file_uuid}_{filename}"

        # Загружаем файл
        self.client.put_object(
            bucket_name,
            object_name,
            data=file_data,
            length=len(file_data),
            content_type=mime_type,
        )

        file_url = f"http://{settings.MINIO_ENDPOINT}/{bucket_name}/{object_name}"

        return InspectionPhoto(
            answer_id=UUID(answer_id),
            file_url=file_url,
            file_size=len(file_data),
            mime_type=mime_type,
        )

    async def get_presigned_url(self, object_name: str, expires=3600) -> str:
        """Получить presigned URL для загрузки/скачивания."""
        return self.client.presigned_get_object("inspectra", object_name, expires=expires)

    async def get_presigned_upload_url(self, object_name: str, mime_type: str, expires=3600) -> dict:
        """Получить presigned URL для загрузки через PUT."""
        upload_url = self.client.presigned_put_object(
            "inspectra", object_name, expires=expires, content_type=mime_type
        )
        return {
            "upload_url": upload_url,
            "file_url": f"http://{settings.MINIO_ENDPOINT}/inspectra/{object_name}",
        }

    async def delete_photo(self, file_url: str) -> bool:
        """Удалить фото из MinIO."""
        # Извлекаем object_name из URL
        try:
            # URL format: http://endpoint/bucket/object_name
            parts = file_url.split("/")
            bucket_idx = parts.index("inspectra") + 1
            object_name = "/".join(parts[bucket_idx:])

            self.client.remove_object("inspectra", object_name)
            return True
        except Exception:
            return False
