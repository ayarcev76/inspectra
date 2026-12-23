"""Push-уведомления: Web Push (VAPID) и мобильные через FCM."""
import logging
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from ..config import settings as app_settings
from ..models.push import MobilePushToken, WebPushSubscription

logger = logging.getLogger(__name__)


def web_push_configured() -> bool:
    return bool(
        app_settings.PUSH_NOTIFICATIONS_ENABLED
        and app_settings.VAPID_PUBLIC_KEY
        and app_settings.VAPID_PRIVATE_KEY
    )


def fcm_configured() -> bool:
    return bool(
        app_settings.PUSH_NOTIFICATIONS_ENABLED
        and (app_settings.FCM_SERVICE_ACCOUNT_FILE or app_settings.FCM_SERVICE_ACCOUNT_JSON)
    )


async def dispatch_push_event(
    db: AsyncSession,
    setting,
    recipients: list[dict],
    title: str,
    body: str,
    data: dict | None = None,
) -> int:
    """Поставить в очередь push-уведомления получателям события.

    Возвращает количество поставленных в очередь задач.
    """
    if not app_settings.PUSH_NOTIFICATIONS_ENABLED:
        return 0
    if not getattr(setting, "push_enabled", False):
        return 0

    user_ids = {
        UUID(str(r["user_id"]))
        for r in recipients
        if r.get("user_id")
    }
    if not user_ids:
        return 0

    payload = data or {}
    queued = 0

    if web_push_configured():
        try:
            result = await db.execute(
                select(WebPushSubscription).where(
                    WebPushSubscription.user_id.in_(user_ids),
                    WebPushSubscription.is_active == True,  # noqa: E712
                )
            )
            subscriptions = list(result.scalars().all())
        except Exception:
            logger.exception("Не удалось загрузить Web Push подписки")
            subscriptions = []

        if subscriptions:
            from ..workers.notification import send_web_push_notification

            for subscription in subscriptions:
                subscription_info = {
                    "endpoint": subscription.endpoint,
                    "keys": {
                        "p256dh": subscription.p256dh,
                        "auth": subscription.auth,
                    },
                }
                try:
                    send_web_push_notification.delay(
                        subscription_info, title, body, payload
                    )
                    queued += 1
                except Exception:
                    logger.exception(
                        "Не удалось поставить Web Push в очередь: user=%s",
                        subscription.user_id,
                    )

    if fcm_configured():
        try:
            result = await db.execute(
                select(MobilePushToken).where(
                    MobilePushToken.user_id.in_(user_ids),
                    MobilePushToken.is_active == True,  # noqa: E712
                )
            )
            tokens = list(result.scalars().all())
        except Exception:
            logger.exception("Не удалось загрузить FCM токены")
            tokens = []

        if tokens:
            from ..workers.notification import send_fcm_notification

            for token_row in tokens:
                try:
                    send_fcm_notification.delay(
                        token_row.token, title, body, payload
                    )
                    queued += 1
                except Exception:
                    logger.exception(
                        "Не удалось поставить FCM Push в очередь: user=%s",
                        token_row.user_id,
                    )

    return queued
