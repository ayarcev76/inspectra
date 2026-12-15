"""Уведомления: SMTP-письма и push через FCM.

По умолчанию канал выключен (``NOTIFICATIONS_ENABLED=false``): задачи
возвращают ``{"status": "disabled"}`` и ничего не отправляют. Для писем нужны
SMTP_* настройки, для push — FCM_SERVER_KEY и device_token.
"""
import json
import logging
import smtplib
import urllib.request
from email.message import EmailMessage

from .app import app

logger = logging.getLogger(__name__)


def _notifications_enabled() -> bool:
    from ..config import settings
    return settings.NOTIFICATIONS_ENABLED


@app.task(name="workers.notification.send_push_notification")
def send_push_notification(
    user_id: str,
    title: str,
    body: str,
    data: dict | None = None,
    device_token: str | None = None,
):
    """Отправка push-уведомления через FCM (legacy HTTP API)."""
    from ..config import settings

    if not _notifications_enabled():
        return {"status": "disabled", "user_id": user_id}
    if not settings.FCM_SERVER_KEY:
        return {"status": "disabled", "reason": "FCM_SERVER_KEY is not configured", "user_id": user_id}
    if not device_token:
        return {"status": "skipped", "reason": "device_token is required", "user_id": user_id}

    payload = json.dumps(
        {
            "to": device_token,
            "notification": {"title": title, "body": body},
            "data": data or {},
        }
    ).encode("utf-8")
    request = urllib.request.Request(
        "https://fcm.googleapis.com/fcm/send",
        data=payload,
        headers={
            "Content-Type": "application/json",
            "Authorization": f"key={settings.FCM_SERVER_KEY}",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=10) as response:
            response.read()
    except Exception:
        logger.exception("Не удалось отправить push для user=%s", user_id)
        raise
    return {"status": "sent", "user_id": user_id}


@app.task(name="workers.notification.send_email_notification")
def send_email_notification(to_email: str, subject: str, body: str):
    """Отправка email через SMTP (настраивается через SMTP_* env)."""
    from ..config import settings

    if not _notifications_enabled():
        return {"status": "disabled", "to": to_email}
    if not settings.SMTP_HOST:
        return {"status": "disabled", "reason": "SMTP_HOST is not configured", "to": to_email}

    message = EmailMessage()
    message["From"] = settings.SMTP_FROM or settings.SMTP_USER
    message["To"] = to_email
    message["Subject"] = subject
    message.set_content(body)

    with smtplib.SMTP(settings.SMTP_HOST, settings.SMTP_PORT, timeout=15) as smtp:
        if settings.SMTP_STARTTLS:
            smtp.starttls()
        if settings.SMTP_USER:
            smtp.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
        smtp.send_message(message)
    return {"status": "sent", "to": to_email}


@app.task(name="workers.notification.notify_new_inspection")
def notify_new_inspection(inspector_id: str, inspection_id: str, device_token: str | None = None):
    """Уведомить инспектора о новом назначении."""
    if not _notifications_enabled():
        return {"status": "disabled"}
    return send_push_notification.delay(
        user_id=inspector_id,
        title="Новая инспекция",
        body=f"Вам назначена новая инспекция (ID: {inspection_id[:8]})",
        data={"inspection_id": inspection_id, "type": "new_inspection"},
        device_token=device_token,
    ).id


@app.task(name="workers.notification.notify_inspection_due")
def notify_inspection_due(
    inspector_id: str,
    inspection_id: str,
    due_date: str,
    device_token: str | None = None,
):
    """Напоминание о предстоящей инспекции."""
    if not _notifications_enabled():
        return {"status": "disabled"}
    return send_push_notification.delay(
        user_id=inspector_id,
        title="Инспекция сегодня",
        body=f"Запланирована инспекция на сегодня (ID: {inspection_id[:8]})",
        data={"inspection_id": inspection_id, "type": "inspection_due", "due_date": due_date},
        device_token=device_token,
    ).id
