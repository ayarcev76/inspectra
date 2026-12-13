"""Unit-тесты для медиа: сериализация фото и проверка доступа.

Тесты не требуют БД и MinIO — проверяют чистые функции.
"""
import pytest
from unittest.mock import MagicMock
from uuid import uuid4

from src.services.media_service import MediaService
from src.api.v1.inspections import _answer_to_dict, _photo_to_dict
from src.api.v1.media import _has_access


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


class TestMediaAccess:
    """Проверка прав доступа к инспекции."""

    def _inspection(self, primary, secondary=None):
        insp = MagicMock()
        insp.primary_inspector_id = primary
        insp.secondary_inspector_id = secondary
        return insp

    def test_admin_has_access(self):
        user = {"sub": str(uuid4()), "roles": ["admin"]}
        insp = self._inspection(uuid4())
        assert _has_access(user, insp) is True

    def test_coordinator_has_access(self):
        user = {"sub": str(uuid4()), "roles": ["coordinator"]}
        insp = self._inspection(uuid4())
        assert _has_access(user, insp) is True

    def test_primary_inspector_has_access(self):
        uid = uuid4()
        user = {"sub": str(uid), "roles": ["inspector"]}
        insp = self._inspection(uid)
        assert _has_access(user, insp) is True

    def test_secondary_inspector_has_access(self):
        uid = uuid4()
        user = {"sub": str(uid), "roles": ["inspector"]}
        insp = self._inspection(uuid4(), secondary=uid)
        assert _has_access(user, insp) is True

    def test_other_inspector_denied(self):
        user = {"sub": str(uuid4()), "roles": ["inspector"]}
        insp = self._inspection(uuid4(), secondary=uuid4())
        assert _has_access(user, insp) is False

    def test_no_inspection_denied(self):
        user = {"sub": str(uuid4()), "roles": ["admin"]}
        assert _has_access(user, None) is False
