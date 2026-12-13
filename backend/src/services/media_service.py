from minio import Minio
from minio.error import S3Error
from uuid import UUID
import uuid as uuid_mod
import io
from typing import TYPE_CHECKING, Tuple

if TYPE_CHECKING:
    from ..models.inspection import InspectionPhoto


class MediaService:
    """Сервис работы с файлами и MinIO (синхронный, запускается в executor)."""

    def __init__(self, endpoint=None, access_key=None, secret_key=None):
        from ..config import settings
        self.settings = settings
        self.bucket = settings.MINIO_BUCKET
        self.client = Minio(
            endpoint or settings.MINIO_ENDPOINT,
            access_key=access_key or settings.MINIO_ACCESS_KEY,
            secret_key=secret_key or settings.MINIO_SECRET_KEY,
            secure=settings.MINIO_SECURE,
        )

    def _ensure_bucket(self, bucket_name: str = None):
        """Создать bucket если не существует."""
        bucket_name = bucket_name or self.bucket
        try:
            if not self.client.bucket_exists(bucket_name):
                self.client.make_bucket(bucket_name)
        except S3Error:
            pass

    def _public_base_url(self) -> str:
        """Базовый URL MinIO, доступный клиенту (для хранения в file_url)."""
        from ..config import settings
        host = settings.MINIO_PUBLIC_ENDPOINT
        if not host:
            base_url = getattr(self.client, "_base_url", None)
            host = getattr(base_url, "netloc", None) if base_url is not None else None
        host = host or settings.MINIO_ENDPOINT
        scheme = "https" if settings.MINIO_SECURE else "http"
        return f"{scheme}://{host}"

    @staticmethod
    def extract_object_name(file_url: str) -> str:
        """Извлечь имя объекта в bucket из сохранённого file_url.

        Поддерживает как полный URL (http://host/bucket/photos/...),
        так и «голое» имя объекта (photos/...).
        """
        if not file_url:
            return ""
        marker = f"/{MediaService._bucket_marker()}/"
        idx = file_url.find(marker)
        if idx != -1:
            return file_url[idx + len(marker):]
        # На случай, если это уже имя объекта
        if "://" not in file_url:
            return file_url.lstrip("/")
        return file_url

    @staticmethod
    def _bucket_marker() -> str:
        from ..config import settings
        return settings.MINIO_BUCKET

    def upload_photo(self, answer_id: str, file_data: bytes, filename: str, mime_type: str) -> "InspectionPhoto":
        """Загрузить фото в MinIO. Возвращает InspectionPhoto (не привязанный к сессии)."""
        self._ensure_bucket()

        file_uuid = uuid_mod.uuid4().hex
        object_name = f"photos/{answer_id}/{file_uuid}_{filename}"

        self.client.put_object(
            self.bucket,
            object_name,
            data=io.BytesIO(file_data),
            length=len(file_data),
            content_type=mime_type,
        )

        from ..models.inspection import InspectionPhoto
        return InspectionPhoto(
            answer_id=UUID(answer_id),
            file_url=f"{self._public_base_url()}/{self.bucket}/{object_name}",
            file_size=len(file_data),
            mime_type=mime_type,
        )

    def get_presigned_url(self, object_name: str, expires=3600) -> str:
        """Получить presigned URL для скачивания."""
        return self.client.presigned_get_object(self.bucket, object_name, expires=expires)

    def get_presigned_upload_url(self, object_name: str, mime_type: str, expires=3600) -> dict:
        """Получить presigned URL для загрузки через PUT."""
        upload_url = self.client.presigned_put_object(
            self.bucket, object_name, expires=expires, content_type=mime_type
        )
        return {
            "upload_url": upload_url,
            "file_url": f"{self._public_base_url()}/{self.bucket}/{object_name}",
        }

    def download_photo(self, file_url: str) -> Tuple[bytes, str]:
        """Скачать объект из MinIO. Возвращает (data, content_type)."""
        object_name = self.extract_object_name(file_url)
        response = self.client.get_object(self.bucket, object_name)
        try:
            data = response.read()
            content_type = response.headers.get("Content-Type") or "application/octet-stream"
        finally:
            response.close()
            response.release_conn()
        return data, content_type

    def delete_photo(self, file_url: str) -> bool:
        """Удалить фото из MinIO по сохранённому file_url."""
        try:
            object_name = self.extract_object_name(file_url)
            if not object_name:
                return False
            self.client.remove_object(self.bucket, object_name)
            return True
        except Exception:
            return False
