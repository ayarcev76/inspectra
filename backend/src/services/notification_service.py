"""Сервис настроек и доставки уведомлений.

События описаны в EVENT_DEFINITIONS. Настройка каждого события хранится в
notification_settings, получатели — в notification_recipients.

Получатели-роли разрешаются с учётом ролевой модели и зон видимости:
- admin — все активные администраторы;
- inspector — назначенные на инспекцию инспекторы (primary/secondary);
- manager — руководители, в чью зону видимости попадает инспекция
  (организация / предприятие / подразделение);
- contractor — подрядчики подрядной организации инспекции.
"""
import logging
from typing import Any
from uuid import UUID

from sqlalchemy import and_, or_, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from ..config import settings as app_settings
from ..models.inspection import Enterprise
from ..models.notification import NotificationRecipient, NotificationSetting, UserNotification
from ..models.user import User, UserRoleEntry

logger = logging.getLogger(__name__)

ROLE_LABELS = {
    "admin": "Администратор",
    "inspector": "Инспектор",
    "manager": "Руководитель",
    "department_manager": "Руководитель подразделения",
    "contractor": "Подрядчик",
}

EVENT_DEFINITIONS: list[dict[str, Any]] = [
    {
        "key": "registration_request_created",
        "title": "Новая заявка на регистрацию",
        "description": "Пользователь подал заявку на регистрацию и ожидает рассмотрения администратором.",
        "scope": "global",
        "default_enabled": True,
        "default_recipients": [{"recipient_type": "role", "role": "admin"}],
    },
    {
        "key": "inspection_started",
        "title": "Начало инспекции",
        "description": "Инспекция переведена в статус «В работе».",
        "scope": "inspection",
        "default_enabled": True,
        "default_recipients": [
            {"recipient_type": "role", "role": "department_manager"},
            {"recipient_type": "role", "role": "contractor"},
        ],
    },
    {
        "key": "inspection_completed",
        "title": "Инспекция завершена",
        "description": "Инспекция переведена в статус «Завершена».",
        "scope": "inspection",
        "default_enabled": True,
        "default_recipients": [{"recipient_type": "role", "role": "manager"}],
    },
    {
        "key": "inspection_critical_violation",
        "title": "Критическое нарушение",
        "description": (
            "Зафиксировано нарушение с флагом «Остановка работ» или «Грубое нарушение»."
        ),
        "scope": "inspection",
        "default_enabled": True,
        "default_recipients": [
            {"recipient_type": "role", "role": "admin"},
            {"recipient_type": "role", "role": "manager"},
            {"recipient_type": "role", "role": "contractor"},
        ],
    },
]

EVENTS_BY_KEY = {item["key"]: item for item in EVENT_DEFINITIONS}


async def ensure_default_settings(db: AsyncSession) -> None:
    """Создать настройки событий по умолчанию, если их ещё нет."""
    result = await db.execute(select(NotificationSetting.event_key))
    existing_keys = set(result.scalars().all())

    created = False
    for event in EVENT_DEFINITIONS:
        if event["key"] in existing_keys:
            continue
        setting = NotificationSetting(
            event_key=event["key"],
            is_enabled=event["default_enabled"],
            email_enabled=True,
            push_enabled=False,
        )
        db.add(setting)
        await db.flush()
        for recipient in event["default_recipients"]:
            db.add(
                NotificationRecipient(
                    setting_id=setting.id,
                    recipient_type=recipient["recipient_type"],
                    role=recipient.get("role"),
                )
            )
        created = True
    if created:
        await db.flush()


async def load_settings(db: AsyncSession) -> list[NotificationSetting]:
    """Загрузить настройки всех событий с получателями в порядке каталога."""
    await ensure_default_settings(db)
    result = await db.execute(
        select(NotificationSetting)
        .options(selectinload(NotificationSetting.recipients))
        .execution_options(populate_existing=True)
    )
    by_key = {s.event_key: s for s in result.scalars().all()}
    ordered = [by_key[event["key"]] for event in EVENT_DEFINITIONS if event["key"] in by_key]
    # Неизвестные события (если появились в БД) тоже не теряем.
    known = set(EVENTS_BY_KEY)
    ordered.extend(s for key, s in by_key.items() if key not in known)
    return ordered


async def get_setting(db: AsyncSession, event_key: str) -> NotificationSetting | None:
    await ensure_default_settings(db)
    result = await db.execute(
        select(NotificationSetting)
        .options(selectinload(NotificationSetting.recipients))
        .where(NotificationSetting.event_key == event_key)
        .execution_options(populate_existing=True)
    )
    return result.scalar_one_or_none()


def serialize_setting(
    setting: NotificationSetting,
    users_by_id: dict | None = None,
) -> dict[str, Any]:
    users_by_id = users_by_id or {}
    definition = EVENTS_BY_KEY.get(setting.event_key)
    return {
        "key": setting.event_key,
        "title": definition["title"] if definition else setting.event_key,
        "description": definition["description"] if definition else "",
        "scope": definition["scope"] if definition else "global",
        "is_enabled": bool(setting.is_enabled),
        "email_enabled": bool(setting.email_enabled),
        "push_enabled": bool(setting.push_enabled),
        "recipients": [
            {
                "id": str(r.id),
                "recipient_type": r.recipient_type,
                "role": r.role,
                "user_id": str(r.user_id) if r.user_id else None,
                "user_name": users_by_id.get(r.user_id).full_name
                if r.user_id in users_by_id
                else None,
                "user_email": users_by_id.get(r.user_id).email
                if r.user_id in users_by_id
                else None,
                "email": r.email,
            }
            for r in sorted(
                setting.recipients or [],
                key=lambda r: (r.recipient_type, r.role or "", str(r.user_id or ""), r.email or ""),
            )
        ],
    }


async def _users_by_ids(db: AsyncSession, user_ids: set) -> list[User]:
    if not user_ids:
        return []
    result = await db.execute(
        select(User).where(User.id.in_(user_ids), User.is_active == True)  # noqa: E712
    )
    return list(result.scalars().all())


async def _users_by_role(db: AsyncSession, role: str) -> list[User]:
    result = await db.execute(
        select(User)
        .join(UserRoleEntry, UserRoleEntry.user_id == User.id)
        .where(User.is_active == True, UserRoleEntry.role == role)  # noqa: E712
        .distinct()
    )
    return list(result.scalars().all())


async def _manager_users_in_zone(db: AsyncSession, inspection) -> list[User]:
    """Руководители, чья область видимости покрывает инспекцию."""
    org_id = getattr(inspection, "organization_id", None)
    if not org_id and getattr(inspection, "enterprise_id", None):
        enterprise = await db.get(Enterprise, inspection.enterprise_id)
        org_id = enterprise.organization_id if enterprise else None

    conditions = []
    if org_id:
        conditions.append(
            and_(
                UserRoleEntry.scope_level == "organization",
                UserRoleEntry.organization_id == org_id,
            )
        )
    if getattr(inspection, "enterprise_id", None):
        conditions.append(
            and_(
                UserRoleEntry.scope_level == "enterprise",
                UserRoleEntry.enterprise_id == inspection.enterprise_id,
            )
        )
    if getattr(inspection, "department_id", None):
        conditions.append(
            and_(
                UserRoleEntry.scope_level == "department",
                UserRoleEntry.department_id == inspection.department_id,
            )
        )
    if not conditions:
        return []

    result = await db.execute(
        select(User)
        .join(UserRoleEntry, UserRoleEntry.user_id == User.id)
        .where(
            User.is_active == True,  # noqa: E712
            UserRoleEntry.role == "manager",
            or_(*conditions),
        )
        .distinct()
    )
    return list(result.scalars().all())


async def _department_manager_users(db: AsyncSession, inspection) -> list[User]:
    """Руководители подразделения, к которому относится инспекция."""
    department_id = getattr(inspection, "department_id", None)
    if not department_id:
        return []
    result = await db.execute(
        select(User)
        .join(UserRoleEntry, UserRoleEntry.user_id == User.id)
        .where(
            User.is_active == True,  # noqa: E712
            UserRoleEntry.role == "manager",
            UserRoleEntry.scope_level == "department",
            UserRoleEntry.department_id == department_id,
        )
        .distinct()
    )
    return list(result.scalars().all())


async def _contractor_users_for_inspection(db: AsyncSession, inspection) -> list[User]:
    contractor_org_id = getattr(inspection, "contractor_organization_id", None)
    if not contractor_org_id:
        return []
    result = await db.execute(
        select(User)
        .join(UserRoleEntry, UserRoleEntry.user_id == User.id)
        .where(
            User.is_active == True,  # noqa: E712
            UserRoleEntry.role == "contractor",
            UserRoleEntry.contractor_organization_id == contractor_org_id,
        )
        .distinct()
    )
    return list(result.scalars().all())


async def resolve_event_recipients(
    db: AsyncSession,
    setting: NotificationSetting,
    inspection=None,
) -> list[dict[str, Any]]:
    """Разрешить получателей события в список {user_id, full_name, email}.

    Возвращает уникальный список по email (без учёта регистра).
    """
    users: list[User] = []
    direct_emails: list[str] = []

    for recipient in (setting.recipients or []):
        if recipient.recipient_type == "role":
            role = recipient.role
            if role == "admin":
                users.extend(await _users_by_role(db, "admin"))
            elif role == "inspector" and inspection is not None:
                ids = {
                    value
                    for value in (
                        getattr(inspection, "primary_inspector_id", None),
                        getattr(inspection, "secondary_inspector_id", None),
                    )
                    if value
                }
                users.extend(await _users_by_ids(db, ids))
            elif role == "manager" and inspection is not None:
                users.extend(await _manager_users_in_zone(db, inspection))
            elif role == "department_manager" and inspection is not None:
                users.extend(await _department_manager_users(db, inspection))
            elif role == "contractor" and inspection is not None:
                users.extend(await _contractor_users_for_inspection(db, inspection))
        elif recipient.recipient_type == "user" and recipient.user_id:
            users.extend(await _users_by_ids(db, {recipient.user_id}))
        elif recipient.recipient_type == "email" and recipient.email:
            direct_emails.append(recipient.email.strip())

    resolved: list[dict[str, Any]] = []
    seen_emails: set[str] = set()
    for user in users:
        email = (user.email or "").strip()
        key = email.lower()
        if not email or key in seen_emails:
            continue
        seen_emails.add(key)
        resolved.append(
            {
                "user_id": str(user.id),
                "full_name": user.full_name,
                "email": email,
            }
        )
    for email in direct_emails:
        key = email.lower()
        if not email or "@" not in email or key in seen_emails:
            continue
        seen_emails.add(key)
        resolved.append({"user_id": None, "full_name": None, "email": email})
    return resolved


def build_message(
    event_key: str,
    inspection=None,
    context: dict[str, Any] | None = None,
) -> tuple[str, str]:
    context = context or {}
    if event_key == "registration_request_created":
        full_name = context.get("full_name") or "Пользователь"
        email = context.get("email") or ""
        suffix = f" ({email})" if email else ""
        return (
            "Новая заявка на регистрацию",
            f"Пользователь {full_name}{suffix} подал заявку на регистрацию.",
        )

    inspection_no = getattr(inspection, "inspection_no", "") if inspection is not None else ""
    if event_key == "inspection_started":
        return (
            "Начало инспекции",
            f"Инспекция {inspection_no} переведена в статус «В работе».",
        )
    if event_key == "inspection_completed":
        violations = getattr(inspection, "violations_count", 0) or 0
        return (
            f"Инспекция {inspection_no} завершена",
            f"Инспекция {inspection_no} завершена. Выявлено нарушений: {violations}.",
        )
    if event_key == "inspection_critical_violation":
        labels = context.get("violation_labels") or "критическое нарушение"
        return (
            f"Критическое нарушение — инспекция {inspection_no}",
            f"В инспекции {inspection_no} зафиксировано: {labels}.",
        )
    title = EVENTS_BY_KEY.get(event_key, {}).get("title", event_key)
    return title, f"Событие {event_key}"


async def dispatch_event(
    db: AsyncSession,
    event_key: str,
    inspection=None,
    context: dict[str, Any] | None = None,
) -> int:
    """Отправить уведомление о событии получателям из настроек.

    Возвращает количество поставленных в очередь писем. Никогда не бросает
    исключение наружу: сбой уведомления не должен ломать основной сценарий.
    """
    try:
        setting = await get_setting(db, event_key)
        if setting is None or not setting.is_enabled:
            return 0
        recipients = await resolve_event_recipients(db, setting, inspection)
        if not recipients:
            return 0
        subject, body = build_message(event_key, inspection, context)
        data: dict[str, Any] = {"event": event_key}
        inspection_id = getattr(inspection, "id", None) if inspection is not None else None
        if inspection_id is not None:
            data["inspection_id"] = str(inspection_id)
            data["url"] = f"/inspections/{inspection_id}"

        # Сохраняем уведомление в inbox каждого получателя-пользователя.
        seen_inbox_users: set[UUID] = set()
        for recipient in recipients:
            raw_user_id = recipient.get("user_id")
            if not raw_user_id:
                continue
            try:
                user_uuid = UUID(str(raw_user_id))
            except (ValueError, TypeError):
                continue
            if user_uuid in seen_inbox_users:
                continue
            seen_inbox_users.add(user_uuid)
            db.add(
                UserNotification(
                    user_id=user_uuid,
                    event_key=event_key,
                    title=subject[:255],
                    body=body,
                    data=data,
                )
            )
        if seen_inbox_users:
            await db.flush()

        queued = 0
        if setting.email_enabled:
            if app_settings.NOTIFICATIONS_ENABLED and app_settings.SMTP_HOST:
                from ..workers.notification import send_email_notification

                for recipient in recipients:
                    email = recipient.get("email")
                    if not email:
                        continue
                    try:
                        send_email_notification.delay(email, subject, body)
                        queued += 1
                    except Exception:
                        logger.exception(
                            "Не удалось поставить письмо в очередь: event=%s to=%s",
                            event_key,
                            email,
                        )
            else:
                logger.info(
                    "Уведомление %s не отправлено по email: доставка отключена (получателей: %d)",
                    event_key,
                    len(recipients),
                )

        if setting.push_enabled:
            from .push_service import dispatch_push_event

            queued += await dispatch_push_event(
                db, setting, recipients, subject, body, data
            )
        return queued
    except Exception:
        logger.exception("Ошибка обработки уведомления %s", event_key)
        return 0
