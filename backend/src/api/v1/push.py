from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from ...api.deps import get_current_user_full
from ...config import settings as app_settings
from ...core.dependencies import get_db
from ...models.push import MobilePushToken, WebPushSubscription
from ...schemas.push import (
    MobilePushRegisterIn,
    MobilePushUnregisterIn,
    WebPushSubscribeIn,
    WebPushUnsubscribeIn,
)
from ...services.push_service import fcm_configured, web_push_configured

router = APIRouter(prefix="/push")


@router.get("/web/config")
async def get_web_push_config(user=Depends(get_current_user_full)):
    """Публичный VAPID-ключ для подписки браузера."""
    return {
        "enabled": web_push_configured(),
        "public_key": app_settings.VAPID_PUBLIC_KEY if web_push_configured() else "",
    }


@router.get("/status")
async def get_push_status(
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Статус push-подключений текущего пользователя."""
    web_count = await db.scalar(
        select(func.count())
        .select_from(WebPushSubscription)
        .where(
            WebPushSubscription.user_id == user.id,
            WebPushSubscription.is_active == True,  # noqa: E712
        )
    )
    mobile_count = await db.scalar(
        select(func.count())
        .select_from(MobilePushToken)
        .where(
            MobilePushToken.user_id == user.id,
            MobilePushToken.is_active == True,  # noqa: E712
        )
    )
    return {
        "web_subscriptions": int(web_count or 0),
        "mobile_tokens": int(mobile_count or 0),
        "web_push_configured": web_push_configured(),
        "fcm_configured": fcm_configured(),
    }


@router.post("/web/subscribe")
async def subscribe_web_push(
    body: WebPushSubscribeIn,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    endpoint = (body.endpoint or "").strip()
    p256dh = (body.p256dh or "").strip()
    auth_secret = (body.auth or "").strip()
    if not endpoint or not p256dh or not auth_secret:
        raise HTTPException(status_code=422, detail="Неполные данные push-подписки")

    existing = await db.scalar(
        select(WebPushSubscription).where(WebPushSubscription.endpoint == endpoint)
    )
    if existing is None:
        db.add(
            WebPushSubscription(
                user_id=user.id,
                endpoint=endpoint,
                p256dh=p256dh,
                auth=auth_secret,
                user_agent=(body.user_agent or "")[:512] or None,
                is_active=True,
            )
        )
    else:
        existing.user_id = user.id
        existing.p256dh = p256dh
        existing.auth = auth_secret
        existing.user_agent = (body.user_agent or "")[:512] or None
        existing.is_active = True
    await db.flush()
    return {"status": "ok"}


@router.delete("/web/subscribe", status_code=status.HTTP_204_NO_CONTENT)
async def unsubscribe_web_push(
    body: WebPushUnsubscribeIn,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    await db.execute(
        delete(WebPushSubscription).where(
            WebPushSubscription.endpoint == body.endpoint.strip(),
            WebPushSubscription.user_id == user.id,
        )
    )
    await db.flush()


@router.post("/mobile/register")
async def register_mobile_push(
    body: MobilePushRegisterIn,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    token = (body.token or "").strip()
    if not token:
        raise HTTPException(status_code=422, detail="Пустой push-токен")

    platform = (body.platform or "android").strip().lower()[:16]
    existing = await db.scalar(
        select(MobilePushToken).where(MobilePushToken.token == token)
    )
    if existing is None:
        db.add(
            MobilePushToken(
                user_id=user.id,
                token=token,
                platform=platform,
                device_id=(body.device_id or "").strip() or None,
                is_active=True,
            )
        )
    else:
        existing.user_id = user.id
        existing.platform = platform
        existing.device_id = (body.device_id or "").strip() or None
        existing.is_active = True
    await db.flush()
    return {"status": "ok"}


@router.delete("/mobile/register", status_code=status.HTTP_204_NO_CONTENT)
async def unregister_mobile_push(
    body: MobilePushUnregisterIn,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    await db.execute(
        delete(MobilePushToken).where(
            MobilePushToken.token == body.token.strip(),
            MobilePushToken.user_id == user.id,
        )
    )
    await db.flush()
