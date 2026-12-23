from datetime import datetime, timezone
from typing import Optional
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import func, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from ...api.deps import get_current_user_full
from ...core.dependencies import get_db
from ...models.notification import UserNotification
from ...services.notification_service import EVENTS_BY_KEY

router = APIRouter(prefix="/notifications/inbox")


def _to_dict(notification: UserNotification) -> dict:
    return {
        "id": str(notification.id),
        "event_key": notification.event_key,
        "title": notification.title,
        "body": notification.body,
        "data": notification.data or {},
        "is_read": bool(notification.is_read),
        "read_at": notification.read_at.isoformat() if notification.read_at else None,
        "created_at": notification.created_at.isoformat()
        if notification.created_at
        else None,
    }


@router.get("")
@router.get("/", include_in_schema=False)
async def list_inbox(
    limit: int = Query(50, ge=1, le=100),
    offset: int = Query(0, ge=0),
    unread_only: bool = False,
    event_key: Optional[str] = Query(None),
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Входящие уведомления текущего пользователя (новые сверху)."""
    unread_count = await db.scalar(
        select(func.count())
        .select_from(UserNotification)
        .where(
            UserNotification.user_id == user.id,
            UserNotification.is_read == False,  # noqa: E712
        )
    )
    total = await db.scalar(
        select(func.count())
        .select_from(UserNotification)
        .where(UserNotification.user_id == user.id)
    )

    stmt = select(UserNotification).where(UserNotification.user_id == user.id)
    if unread_only:
        stmt = stmt.where(UserNotification.is_read == False)  # noqa: E712
    if event_key:
        stmt = stmt.where(UserNotification.event_key == event_key)
    stmt = (
        stmt.order_by(UserNotification.created_at.desc(), UserNotification.id.desc())
        .limit(limit)
        .offset(offset)
    )
    result = await db.execute(stmt)
    items = list(result.scalars().all())

    type_rows = await db.execute(
        select(UserNotification.event_key, func.count())
        .where(UserNotification.user_id == user.id)
        .group_by(UserNotification.event_key)
    )
    event_types = [
        {
            "key": key,
            "label": EVENTS_BY_KEY.get(key, {}).get("title", key),
            "count": int(count or 0),
        }
        for key, count in type_rows.all()
    ]
    event_types.sort(key=lambda item: item["label"])

    return {
        "items": [_to_dict(item) for item in items],
        "unread_count": int(unread_count or 0),
        "total": int(total or 0),
        "event_types": event_types,
    }


@router.get("/unread-count")
async def get_unread_count(
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    unread_count = await db.scalar(
        select(func.count())
        .select_from(UserNotification)
        .where(
            UserNotification.user_id == user.id,
            UserNotification.is_read == False,  # noqa: E712
        )
    )
    return {"unread_count": int(unread_count or 0)}


@router.post("/{notification_id}/read")
async def mark_notification_read(
    notification_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    try:
        parsed_id = UUID(notification_id)
    except (ValueError, TypeError):
        raise HTTPException(status_code=422, detail="Некорректный идентификатор уведомления")

    notification = await db.get(UserNotification, parsed_id)
    if notification is None or notification.user_id != user.id:
        raise HTTPException(status_code=404, detail="Уведомление не найдено")

    if not notification.is_read:
        notification.is_read = True
        notification.read_at = datetime.now(timezone.utc)
        await db.flush()
    return {"status": "ok", "id": str(notification.id), "is_read": True}


@router.post("/read-all")
async def mark_all_notifications_read(
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    result = await db.execute(
        update(UserNotification)
        .where(
            UserNotification.user_id == user.id,
            UserNotification.is_read == False,  # noqa: E712
        )
        .values(is_read=True, read_at=datetime.now(timezone.utc))
    )
    await db.flush()
    return {"updated": int(result.rowcount or 0)}


@router.delete("/{notification_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_notification(
    notification_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    try:
        parsed_id = UUID(notification_id)
    except (ValueError, TypeError):
        raise HTTPException(status_code=422, detail="Некорректный идентификатор уведомления")

    notification = await db.get(UserNotification, parsed_id)
    if notification is None or notification.user_id != user.id:
        raise HTTPException(status_code=404, detail="Уведомление не найдено")
    await db.delete(notification)
    await db.flush()
