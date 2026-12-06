from minio import Minio
from minio.error import S3Error
from uuid import UUID
import uuid as uuid_mod


class MediaService:
    """Сервис работы с файлами и MinIO (синхронный, запускается в executor)."""

    def __init__(self, endpoint=None, access_key=None, secret_key=None):
        from ..config import settings
        self.client = Minio(
            endpoint or settings.MINIO_ENDPOINT,
            access_key=access_key or settings.MINIO_ACCESS_KEY,
            secret_key=secret_key or settings.MINIO_SECRET_KEY,
            secure=False,
        )

    def _ensure_bucket(self, bucket_name="inspectra"):
        """Создать bucket если не существует."""
        try:
            if not self.client.bucket_exists(bucket_name):
                self.client.make_bucket(bucket_name)
        except S3Error:
            pass

    def upload_photo(self, answer_id: str, file_data: bytes, filename: str, mime_type: str) -> "InspectionPhoto":
        """Загрузить фото в MinIO. Возвращает InspectionPhoto dict."""
        self._ensure_bucket()

        file_uuid = uuid_mod.uuid4().hex
        object_name = f"photos/{answer_id}/{file_uuid}_{filename}"

        self.client.put_object(
            "inspectra",
            object_name,
            data=file_data,
            length=len(file_data),
            content_type=mime_type,
        )

        from ..models.inspection import InspectionPhoto
        return InspectionPhoto(
            answer_id=UUID(answer_id),
            file_url=f"http://{self.client._base_url.netloc}/inspectra/{object_name}",
            file_size=len(file_data),
            mime_type=mime_type,
        )

    def get_presigned_url(self, object_name: str, expires=3600) -> str:
        """Получить presigned URL для скачивания."""
        return self.client.presigned_get_object("inspectra", object_name, expires=expires)

    def get_presigned_upload_url(self, object_name: str, mime_type: str, expires=3600) -> dict:
        """Получить presigned URL для загрузки через PUT."""
        upload_url = self.client.presigned_put_object(
            "inspectra", object_name, expires=expires, content_type=mime_type
        )
        return {
            "upload_url": upload_url,
            "file_url": f"http://{self.client._base_url.netloc}/inspectra/{object_name}",
        }

    def delete_photo(self, object_name: str) -> bool:
        """Удалить фото из MinIO."""
        try:
            self.client.remove_object("inspectra", object_name)
            return True
        except Exception:
            return False
