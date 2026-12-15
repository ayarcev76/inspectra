"""Запись tombstone-меток для delta-синхронизации мобильных клиентов."""

import json
from datetime import datetime, timezone
from uuid import UUID

from sqlalchemy.ext.asyncio import AsyncSession

from ..models.sync import SyncTombstone


def _payload_with_inspectors(inspection, payload: dict | None = None) -> dict:
    data = dict(payload or {})
    if inspection is not None:
        primary = getattr(inspection, "primary_inspector_id", None)
        secondary = getattr(inspection, "secondary_inspector_id", None)
        if primary:
            data.setdefault("primary_inspector_id", str(primary))
        if secondary:
            data.setdefault("secondary_inspector_id", str(secondary))
        enterprise_id = getattr(inspection, "enterprise_id", None)
        if enterprise_id:
            data.setdefault("enterprise_id", str(enterprise_id))
    return data


async def add_tombstone(
    db: AsyncSession,
    entity_type: str,
    entity_id: str,
    *,
    inspection=None,
    inspection_id: UUID | None = None,
    enterprise_id: UUID | None = None,
    payload: dict | None = None,
) -> SyncTombstone:
    """Сохранить метку удаления сущности.

    Для проверки доступа при выдаче tombstone в delta-sync сохраняем
    идентификаторы инспекции, предприятия и инспекторов.
    """
    if inspection is not None:
        inspection_id = inspection_id or getattr(inspection, "id", None)
        enterprise_id = enterprise_id or getattr(inspection, "enterprise_id", None)
    elif payload:
        if inspection_id is None and payload.get("inspection_id"):
            try:
                inspection_id = UUID(str(payload["inspection_id"]))
            except (ValueError, TypeError):
                inspection_id = None
        if enterprise_id is None and payload.get("enterprise_id"):
            try:
                enterprise_id = UUID(str(payload["enterprise_id"]))
            except (ValueError, TypeError):
                enterprise_id = None

    data = _payload_with_inspectors(inspection, payload)
    tombstone = SyncTombstone(
        entity_type=entity_type,
        entity_id=str(entity_id),
        inspection_id=inspection_id,
        enterprise_id=enterprise_id,
        payload_json=json.dumps(data, ensure_ascii=False) if data else None,
        deleted_at=datetime.now(timezone.utc),
    )
    db.add(tombstone)
    return tombstone
