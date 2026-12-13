from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import List

from ...core.dependencies import get_db
from ...models.system_setting import SystemSetting
from ...api.v1.registration import get_admin_user

router = APIRouter(prefix="/settings")


# ── Дефолтные настройки ──────────────────────────────────────────────

DEFAULT_SETTINGS = [
    {"key": "web_inspection_creation", "value": True, "setting_type": "boolean"},
    {"key": "auto_generate_acts", "value": True, "setting_type": "boolean"},
    {"key": "data_quality_rating", "value": False, "setting_type": "boolean"},
    {"key": "weekly_pptx_reports", "value": False, "setting_type": "boolean"},
    {"key": "mobile_sync_batch_size", "value": 100, "setting_type": "integer"},
    {"key": "mobile_sync_interval_minutes", "value": 5, "setting_type": "integer"},
    {"key": "mobile_sync_max_retries", "value": 3, "setting_type": "integer"},
]


def _resolve_value(value: any, setting_type: str) -> any:
    """Привести значение к нужному типу."""
    if setting_type == "boolean":
        if isinstance(value, str):
            return value.lower() in ("true", "1", "yes")
        return bool(value)
    elif setting_type == "integer":
        return int(value)
    elif setting_type == "string":
        return str(value)
    return value


def _setting_to_dict(s: SystemSetting) -> dict:
    return {
        "id": str(s.id),
        "key": s.key,
        "value": s.value,
        "setting_type": s.setting_type,
        "created_at": s.created_at.isoformat() if s.created_at else None,
        "updated_at": s.updated_at.isoformat() if s.updated_at else None,
    }


async def _ensure_default_settings(db: AsyncSession):
    """Создать дефолтные настройки, если их ещё нет."""
    result = await db.execute(select(SystemSetting))
    existing = {s.key: s for s in result.scalars().all()}

    for default in DEFAULT_SETTINGS:
        if default["key"] not in existing:
            setting = SystemSetting(
                key=default["key"],
                value=default["value"],
                setting_type=default["setting_type"],
            )
            db.add(setting)


# ── GET /settings/all ───────────────────────────────────────────────

@router.get("/all", response_model=List[dict])
async def get_all_settings(
    db: AsyncSession = Depends(get_db),
    _admin = Depends(get_admin_user),
):
    await _ensure_default_settings(db)

    result = await db.execute(
        select(SystemSetting).order_by(SystemSetting.key)
    )
    settings = result.scalars().all()
    return [_setting_to_dict(s) for s in settings]


# ── GET /settings/{key} ────────────────────────────────────────────

@router.get("/{key}", response_model=dict)
async def get_setting(
    key: str,
    db: AsyncSession = Depends(get_db),
    _admin = Depends(get_admin_user),
):
    await _ensure_default_settings(db)

    result = await db.execute(
        select(SystemSetting).where(SystemSetting.key == key)
    )
    setting = result.scalar_one_or_none()

    if not setting:
        raise HTTPException(status_code=404, detail=f"Настройка '{key}' не найдена")

    return _setting_to_dict(setting)


# ── PUT /settings/{key} ────────────────────────────────────────────

@router.put("/{key}", response_model=dict)
async def update_setting(
    key: str,
    body: dict,
    db: AsyncSession = Depends(get_db),
    _admin = Depends(get_admin_user),
):
    await _ensure_default_settings(db)

    result = await db.execute(
        select(SystemSetting).where(SystemSetting.key == key)
    )
    setting = result.scalar_one_or_none()

    if not setting:
        raise HTTPException(status_code=404, detail=f"Настройка '{key}' не найдена")

    new_value = body.get("value")
    if new_value is None:
        raise HTTPException(status_code=400, detail="Поле 'value' обязательно")

    setting.value = _resolve_value(new_value, setting.setting_type)

    # flush сохраняет изменение в БД до refresh, иначе refresh перетрёт его
    await db.flush()
    await db.refresh(setting)

    return _setting_to_dict(setting)


# ── PATCH /settings/bulk ──────────────────────────────────────────

@router.patch("/bulk", response_model=List[dict])
async def update_settings_bulk(
    body: List[dict],
    db: AsyncSession = Depends(get_db),
    _admin = Depends(get_admin_user),
):
    await _ensure_default_settings(db)

    keys_to_update = {item["key"]: item["value"] for item in body if "key" in item and "value" in item}

    if not keys_to_update:
        raise HTTPException(status_code=400, detail="Список настроек пуст")

    updated = []
    for k, v in keys_to_update.items():
        result = await db.execute(
            select(SystemSetting).where(SystemSetting.key == k)
        )
        setting = result.scalar_one_or_none()
        if not setting:
            continue

        setting.value = _resolve_value(v, setting.setting_type)
        updated.append(setting)

    await db.flush()
    for s in updated:
        await db.refresh(s)

    return [_setting_to_dict(s) for s in updated]
