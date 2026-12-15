from minio import Minio
from minio.error import S3Error
from uuid import UUID
import uuid as uuid_mod
import io
from typing import TYPE_CHECKING, Tuple

if TYPE_CHECKING:
    from ..models.inspection import InspectionPhoto


ALLOWED_IMAGE_MIME = {
    "image/jpeg": ".jpg",
    "image/png": ".png",
    "image/webp": ".webp",
}
MAX_PHOTO_SIZE_MB = 10


def detect_image_mime(data: bytes) -> str | None:
    """Определить MIME изображения по магическим байтам.

    Возвращает MIME только для разрешённых форматов (JPEG/PNG/WebP),
    иначе ``None``. Content-Type из запроса не используется как источник истины.
    """
    if not data:
        return None
    if data.startswith(b"\xff\xd8\xff"):
        return "image/jpeg"
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return "image/png"
    if len(data) >= 12 and data[0:4] == b"RIFF" and data[8:12] == b"WEBP":
        return "image/webp"
    return None


def validate_image_bytes(data: bytes, max_size_bytes: int) -> str:
    """Проверить размер и формат изображения. Возвращает определённый MIME."""
    if not data:
        raise ValueError("Файл пуст")
    if len(data) > max_size_bytes:
        raise ValueError(f"Файл больше {max_size_bytes // (1024 * 1024)} МБ")
    mime = detect_image_mime(data)
    if mime not in ALLOWED_IMAGE_MIME:
        raise ValueError("Допускаются только изображения JPEG, PNG или WebP")
    return mime


class MediaService:
    """Сервис работы с файлами и MinIO (синхронный, запускается в executor)."""

    def __init__(self, endpoint=None, access_key=None, secret_key=None):
        from ..config import settings
        self.settings = settings
        self.bucket = settings.MINIO_BUCKET
        self.max_photo_size_bytes = settings.MAX_PHOTO_SIZE_MB * 1024 * 1024
        self.client = Minio(
            endpoint or settings.MINIO_ENDPOINT,
            access_key=access_key or settings.MINIO_ACCESS_KEY,
            secret_key=secret_key or settings.MINIO_SECRET_KEY,
            secure=settings.MINIO_SECURE,
        )

    def _ensure_bucket(self, bucket_name: str = None):
        """Создать приватный bucket если не существует."""
        bucket_name = bucket_name or self.bucket
        try:
            if not self.client.bucket_exists(bucket_name):
                self.client.make_bucket(bucket_name)
        except S3Error:
            pass

    @staticmethod
    def extract_object_name(file_url: str) -> str:
        """Извлечь имя объекта в bucket из сохранённого значения.

        Поддерживает как полный URL (http://host/bucket/photos/...),
        так и «голое» имя объекта (photos/...). Новые записи хранят только
        имя объекта, старые — полный публичный URL.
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

    def upload_object(self, object_name: str, data: bytes, content_type: str) -> str:
        """Загрузить произвольный объект в приватный bucket. Возвращает object key."""
        self._ensure_bucket()
        self.client.put_object(
            self.bucket,
            object_name,
            data=io.BytesIO(data),
            length=len(data),
            content_type=content_type,
        )
        return object_name

    def upload_photo(self, answer_id: str, file_data: bytes, filename: str, mime_type: str) -> "InspectionPhoto":
        """Загрузить фото в MinIO. Возвращает InspectionPhoto (не привязанный к сессии).

        MIME определяется по магическим байтам, а не по заголовку запроса.
        В ``file_url`` сохраняется object key, а не публичный URL.
        """
        detected_mime = validate_image_bytes(file_data, self.max_photo_size_bytes)

        suffix = ALLOWED_IMAGE_MIME[detected_mime]
        safe_stem = "photo"
        if filename:
            stem = filename.rsplit("/", 1)[-1].rsplit("\\", 1)[-1]
            stem = stem.rsplit(".", 1)[0]
            safe_stem = "".join(ch for ch in stem if ch.isalnum() or ch in "-_")[:64] or "photo"
        file_uuid = uuid_mod.uuid4().hex
        object_name = f"photos/{answer_id}/{file_uuid}_{safe_stem}{suffix}"

        stored_key = self.upload_object(object_name, file_data, detected_mime)

        from ..models.inspection import InspectionPhoto
        return InspectionPhoto(
            answer_id=UUID(answer_id),
            file_url=stored_key,
            file_size=len(file_data),
            mime_type=detected_mime,
        )

    def get_presigned_url(self, object_name: str, expires=3600) -> str:
        """Получить presigned URL для скачивания."""
        return self.client.presigned_get_object(self.bucket, object_name, expires=expires)

    def get_presigned_upload_url(self, object_name: str, mime_type: str, expires=3600) -> dict:
        """Получить presigned URL для загрузки через PUT."""
        self._ensure_bucket()
        upload_url = self.client.presigned_put_object(
            self.bucket, object_name, expires=expires, content_type=mime_type
        )
        return {
            "upload_url": upload_url,
            "object_key": object_name,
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
        """Удалить фото из MinIO по сохранённому object key или URL."""
        try:
            object_name = self.extract_object_name(file_url)
            if not object_name:
                return False
            self.client.remove_object(self.bucket, object_name)
            return True
        except Exception:
            return False
