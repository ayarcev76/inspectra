from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from ...api.v1.registration import get_admin_user
from ...config import settings as app_settings
from ...core.dependencies import get_db
from ...models.notification import NotificationRecipient, NotificationSetting
from ...models.user import User
from ...schemas.notification import NotificationSettingUpdate
from ...services.notification_service import (
    EVENTS_BY_KEY,
    ROLE_LABELS,
    ensure_default_settings,
    load_settings,
    serialize_setting,
)
from ...services.push_service import fcm_configured, web_push_configured

router = APIRouter(prefix="/notifications")


def _validate_recipients(recipients) -> None:
    for recipient in recipients:
        if recipient.recipient_type == "role":
            if recipient.role not in ROLE_LABELS:
                raise HTTPException(
                    status_code=422,
                    detail=f"Неизвестная роль получателя: {recipient.role}",
                )
        elif recipient.recipient_type == "user":
            if not recipient.user_id:
                raise HTTPException(
                    status_code=422,
                    detail="Для получателя-пользователя укажите user_id",
                )
        elif recipient.recipient_type == "email":
            email = (recipient.email or "").strip()
            if not email or "@" not in email:
                raise HTTPException(
                    status_code=422,
                    detail="Укажите корректный email получателя",
                )


@router.get("/settings")
async def get_notification_settings(
    db: AsyncSession = Depends(get_db),
    _admin=Depends(get_admin_user),
):
    """Настройки уведомлений по всем событиям + справочники для формы."""
    await ensure_default_settings(db)
    settings_list = await load_settings(db)

    users_result = await db.execute(
        select(User)
        .where(User.is_active == True)  # noqa: E712
        .options(selectinload(User.user_roles))
        .order_by(User.full_name)
    )
    users = list(users_result.scalars().all())
    users_by_id = {u.id: u for u in users}

    return {
        "events": [serialize_setting(s, users_by_id) for s in settings_list],
        "roles": [{"value": key, "label": label} for key, label in ROLE_LABELS.items()],
        "users": [
            {
                "id": str(u.id),
                "full_name": u.full_name,
                "email": u.email,
                "roles": [r.role for r in (u.user_roles or [])],
            }
            for u in users
        ],
        "delivery": {
            "notifications_enabled": bool(app_settings.NOTIFICATIONS_ENABLED),
            "smtp_configured": bool(app_settings.SMTP_HOST),
            "web_push_configured": web_push_configured(),
            "mobile_push_configured": fcm_configured(),
        },
    }


@router.put("/settings/{event_key}")
async def update_notification_setting(
    event_key: str,
    body: NotificationSettingUpdate,
    db: AsyncSession = Depends(get_db),
    _admin=Depends(get_admin_user),
):
    """Обновить настройку события: включение, каналы и получателей."""
    if event_key not in EVENTS_BY_KEY:
        raise HTTPException(status_code=404, detail="Неизвестное событие уведомлений")

    _validate_recipients(body.recipients)

    await ensure_default_settings(db)
    result = await db.execute(
        select(NotificationSetting)
        .options(selectinload(NotificationSetting.recipients))
        .where(NotificationSetting.event_key == event_key)
    )
    setting = result.scalar_one_or_none()
    if setting is None:
        raise HTTPException(status_code=404, detail="Настройка события не найдена")
    setting_id = setting.id

    setting.is_enabled = body.is_enabled
    setting.email_enabled = body.email_enabled
    setting.push_enabled = body.push_enabled

    # Заменяем список получателей целиком.
    for existing in list(setting.recipients):
        await db.delete(existing)
    await db.flush()

    for recipient in body.recipients:
        db.add(
            NotificationRecipient(
                setting_id=setting_id,
                recipient_type=recipient.recipient_type,
                role=recipient.role if recipient.recipient_type == "role" else None,
                user_id=recipient.user_id if recipient.recipient_type == "user" else None,
                email=(recipient.email or "").strip()
                if recipient.recipient_type == "email"
                else None,
            )
        )
    await db.flush()
    db.expire_all()

    refreshed = await db.execute(
        select(NotificationSetting)
        .options(selectinload(NotificationSetting.recipients))
        .where(NotificationSetting.id == setting_id)
    )
    setting = refreshed.scalar_one()

    users_result = await db.execute(select(User))
    users_by_id = {u.id: u for u in users_result.scalars().all()}
    return serialize_setting(setting, users_by_id)
