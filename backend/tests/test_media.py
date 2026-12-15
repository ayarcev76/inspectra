"""Unit-тесты для медиа: сериализация фото и проверка доступа.

Тесты не требуют БД и MinIO — проверяют чистые функции.
"""
import pytest
from unittest.mock import MagicMock
from uuid import uuid4

from src.services.media_service import (
    ALLOWED_IMAGE_MIME,
    MediaService,
    detect_image_mime,
    validate_image_bytes,
)
from src.api.v1.inspections import _answer_to_dict, _photo_to_dict
from src.api.deps import ensure_inspection_access


JPEG_BYTES = b"\xff\xd8\xff\xe0" + b"\x00" * 64
PNG_BYTES = b"\x89PNG\r\n\x1a\n" + b"\x00" * 64
WEBP_BYTES = b"RIFF" + (100).to_bytes(4, "little") + b"WEBP" + b"\x00" * 64
SVG_BYTES = b'<svg xmlns="http://www.w3.org/2000/svg"></svg>'


class TestImageValidation:
    """Тип определяется по магическим байтам, SVG запрещён."""

    def test_detects_jpeg(self):
        assert detect_image_mime(JPEG_BYTES) == "image/jpeg"
        assert validate_image_bytes(JPEG_BYTES, 1024) == "image/jpeg"

    def test_detects_png(self):
        assert detect_image_mime(PNG_BYTES) == "image/png"

    def test_detects_webp(self):
        assert detect_image_mime(WEBP_BYTES) == "image/webp"

    def test_rejects_svg(self):
        assert detect_image_mime(SVG_BYTES) is None
        with pytest.raises(ValueError):
            validate_image_bytes(SVG_BYTES, 1024)

    def test_rejects_spoofed_content_type(self):
        # Заявлен JPEG, но байты — SVG: проверка по магическим байтам не пропускает.
        assert detect_image_mime(SVG_BYTES) is None
        with pytest.raises(ValueError):
            validate_image_bytes(SVG_BYTES, 1024)

    def test_rejects_empty(self):
        with pytest.raises(ValueError):
            validate_image_bytes(b"", 1024)

    def test_rejects_oversized(self):
        with pytest.raises(ValueError):
            validate_image_bytes(JPEG_BYTES, len(JPEG_BYTES) - 1)

    def test_allowed_formats_are_limited(self):
        assert set(ALLOWED_IMAGE_MIME) == {"image/jpeg", "image/png", "image/webp"}


def _make_photo(**overrides):
    p = MagicMock()
    p.id = overrides.get("id", uuid4())
    p.answer_id = overrides.get("answer_id", uuid4())
    p.file_url = overrides.get("file_url", "http://localhost:9000/inspectra/photos/a/b.jpg")
    p.file_size = overrides.get("file_size", 1234)
    p.mime_type = overrides.get("mime_type", "image/jpeg")
    p.latitude = overrides.get("latitude", None)
    p.longitude = overrides.get("longitude", None)
    return p


class TestExtractObjectName:
    """Извлечение имени объекта из сохранённого file_url."""

    def test_full_url(self):
        url = "http://localhost:9000/inspectra/photos/abc/def.jpg"
        assert MediaService.extract_object_name(url) == "photos/abc/def.jpg"

    def test_https_url(self):
        url = "https://storage.example.com/inspectra/photos/abc/def.png"
        assert MediaService.extract_object_name(url) == "photos/abc/def.png"

    def test_bare_object_name(self):
        assert MediaService.extract_object_name("photos/abc/def.jpg") == "photos/abc/def.jpg"

    def test_empty(self):
        assert MediaService.extract_object_name("") == ""


class TestPhotoSerialization:
    """Сериализация фото в ответе на пункт чек-листа."""

    def test_photo_to_dict(self):
        pid = uuid4()
        aid = uuid4()
        photo = _make_photo(id=pid, answer_id=aid, latitude=55.7, longitude=37.6)
        result = _photo_to_dict(photo)
        assert result["id"] == str(pid)
        assert result["answer_id"] == str(aid)
        assert result["mime_type"] == "image/jpeg"
        assert result["latitude"] == 55.7
        assert result["longitude"] == 37.6

    def test_answer_to_dict_without_photos(self):
        answer = MagicMock()
        answer.id = uuid4()
        answer.inspection_checklist_id = uuid4()
        answer.checklist_item_id = uuid4()
        answer.status = "pass"
        answer.na_subtype = None
        answer.comment = None
        answer.answered_at = None
        answer.is_offline = False
        answer.synced_at = None
        answer.photos = []

        result = _answer_to_dict(answer)
        assert result["photos"] == []

    def test_answer_to_dict_with_photos(self):
        answer = MagicMock()
        answer.id = uuid4()
        answer.inspection_checklist_id = uuid4()
        answer.checklist_item_id = uuid4()
        answer.status = "fail"
        answer.na_subtype = None
        answer.comment = "Ограждение отсутствует"
        answer.answered_at = None
        answer.is_offline = False
        answer.synced_at = None
        photo = _make_photo(answer_id=answer.id)
        answer.photos = [photo]

        result = _answer_to_dict(answer)
        assert len(result["photos"]) == 1
        assert result["photos"][0]["answer_id"] == str(answer.id)


class TestInspectionAccess:
    """Доступ к медиа вычисляется через ensure_inspection_access (роли из БД)."""

    def _user(self, role, uid, enterprise_id=None):
        user = MagicMock()
        user.id = uid
        entry = MagicMock()
        entry.role = role
        entry.enterprise_id = enterprise_id
        entry.organization_id = None
        entry.department_id = None
        entry.scope_level = "department"
        user.user_roles = [entry]
        return user

    def _inspection(self, primary, secondary=None):
        insp = MagicMock()
        insp.primary_inspector_id = primary
        insp.secondary_inspector_id = secondary
        insp.enterprise_id = uuid4()
        insp.organization_id = None
        return insp

    async def test_admin_has_access(self):
        db = MagicMock()
        user = self._user("admin", uuid4())
        await ensure_inspection_access(db, user, self._inspection(uuid4()))

    async def test_owner_has_access(self):
        db = MagicMock()
        uid = uuid4()
        user = self._user("inspector", uid)
        await ensure_inspection_access(db, user, self._inspection(uid))

    async def test_foreign_inspector_denied(self):
        from fastapi import HTTPException

        db = MagicMock()
        user = self._user("inspector", uuid4())
        insp = self._inspection(uuid4(), secondary=uuid4())
        with pytest.raises(HTTPException) as exc:
            await ensure_inspection_access(db, user, insp)
        assert exc.value.status_code == 403
