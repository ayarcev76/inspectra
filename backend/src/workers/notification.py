"""Уведомления: SMTP-письма, Web Push (VAPID) и мобильный FCM HTTP v1.

Для писем нужны SMTP_* и NOTIFICATIONS_ENABLED=true.
Для Web Push — VAPID_PUBLIC_KEY/VAPID_PRIVATE_KEY.
Для FCM — сервисный аккаунт Firebase (FCM_SERVICE_ACCOUNT_FILE или
FCM_SERVICE_ACCOUNT_JSON) и FCM_PROJECT_ID (или project_id из аккаунта).
"""
import base64
import json
import logging
import smtplib
import urllib.error
import urllib.request
from email.message import EmailMessage

from .app import app

logger = logging.getLogger(__name__)


def _notifications_enabled() -> bool:
    from ..config import settings
    return settings.NOTIFICATIONS_ENABLED


def _push_enabled() -> bool:
    from ..config import settings
    return settings.PUSH_NOTIFICATIONS_ENABLED


def _normalize_pem(value: str) -> str:
    return (value or "").strip().replace("\\n", "\n")


def _vapid_private_key_for_pywebpush(value: str) -> str:
    """Привести VAPID private key к формату, который понимает py_vapid.

    py_vapid принимает base64url raw 32-байтный ключ; в окружении ключ может
    храниться как PEM. Поддерживаем оба варианта.
    """
    pem = _normalize_pem(value)
    if "-----BEGIN" not in pem:
        return pem.strip()
    try:
        from cryptography.hazmat.primitives import serialization

        key = serialization.load_pem_private_key(pem.encode("utf-8"), password=None)
        raw = key.private_numbers().private_value.to_bytes(32, "big")
        return base64.urlsafe_b64encode(raw).decode("ascii").rstrip("=")
    except Exception:
        logger.exception("Не удалось преобразовать VAPID-ключ из PEM")
        return pem


def _load_fcm_credentials():
    from google.oauth2 import service_account

    from ..config import settings

    scopes = ["https://www.googleapis.com/auth/firebase.messaging"]
    raw = (settings.FCM_SERVICE_ACCOUNT_JSON or "").strip()
    if raw:
        info = json.loads(raw)
        return service_account.Credentials.from_service_account_info(
            info, scopes=scopes
        )
    path = (settings.FCM_SERVICE_ACCOUNT_FILE or "").strip()
    if path:
        return service_account.Credentials.from_service_account_file(
            path, scopes=scopes
        )
    return None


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


@app.task(name="workers.notification.send_web_push_notification")
def send_web_push_notification(
    subscription_info: dict,
    title: str,
    body: str,
    data: dict | None = None,
):
    """Отправить Web Push в браузер через VAPID (pywebpush)."""
    from ..config import settings

    if not _push_enabled():
        return {"status": "disabled", "reason": "PUSH_NOTIFICATIONS_ENABLED=false"}
    if not settings.VAPID_PRIVATE_KEY or not settings.VAPID_PUBLIC_KEY:
        return {"status": "disabled", "reason": "VAPID keys are not configured"}

    try:
        from pywebpush import WebPushException, webpush
    except Exception:
        logger.exception("pywebpush не установлен")
        return {"status": "disabled", "reason": "pywebpush is not installed"}

    payload = json.dumps(
        {"title": title, "body": body, "data": data or {}},
        ensure_ascii=False,
    )
    try:
        webpush(
            subscription_info=subscription_info,
            data=payload,
            vapid_private_key=_vapid_private_key_for_pywebpush(settings.VAPID_PRIVATE_KEY),
            vapid_claims={"sub": settings.VAPID_SUBJECT or "mailto:admin@inspectra.ru"},
            timeout=15,
        )
        return {"status": "sent"}
    except WebPushException as exc:
        status_code = getattr(getattr(exc, "response", None), "status_code", None)
        logger.warning("Web Push не доставлен (code=%s): %s", status_code, exc)
        return {"status": "failed", "code": status_code}
    except Exception:
        logger.exception("Не удалось отправить Web Push")
        return {"status": "failed"}


@app.task(name="workers.notification.send_fcm_notification")
def send_fcm_notification(
    token: str,
    title: str,
    body: str,
    data: dict | None = None,
):
    """Отправить push на мобильное устройство через FCM HTTP v1."""
    from ..config import settings

    if not _push_enabled():
        return {"status": "disabled", "reason": "PUSH_NOTIFICATIONS_ENABLED=false"}
    if not token:
        return {"status": "skipped", "reason": "token is required"}

    try:
        from google.auth.transport.requests import Request as GoogleAuthRequest
    except Exception:
        logger.exception("google-auth не установлен")
        return {"status": "disabled", "reason": "google-auth is not installed"}

    credentials = _load_fcm_credentials()
    if credentials is None:
        return {"status": "disabled", "reason": "FCM service account is not configured"}

    project_id = (settings.FCM_PROJECT_ID or "").strip() or getattr(
        credentials, "project_id", ""
    )
    if not project_id:
        return {"status": "disabled", "reason": "FCM_PROJECT_ID is not configured"}

    credentials.refresh(GoogleAuthRequest())

    message_data = {
        str(key): str(value)
        for key, value in (data or {}).items()
        if value is not None
    }
    payload = {
        "message": {
            "token": token,
            "notification": {"title": title, "body": body},
            "data": message_data,
        }
    }
    request = urllib.request.Request(
        f"https://fcm.googleapis.com/v1/projects/{project_id}/messages:send",
        data=json.dumps(payload, ensure_ascii=False).encode("utf-8"),
        headers={
            "Authorization": f"Bearer {credentials.token}",
            "Content-Type": "application/json; charset=utf-8",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=15) as response:
            response.read()
        return {"status": "sent"}
    except urllib.error.HTTPError as exc:
        detail = ""
        try:
            detail = exc.read().decode("utf-8", errors="replace")[:500]
        except Exception:
            pass
        logger.warning("FCM не доставлен (code=%s): %s", exc.code, detail)
        return {"status": "failed", "code": exc.code, "detail": detail}
    except Exception:
        logger.exception("Не удалось отправить FCM push")
        return {"status": "failed"}


@app.task(name="workers.notification.send_push_notification")
def send_push_notification(
    user_id: str,
    title: str,
    body: str,
    data: dict | None = None,
    device_token: str | None = None,
):
    """Совместимый алиас для отправки push на конкретное устройство."""
    if not _push_enabled():
        return {"status": "disabled", "user_id": user_id}
    if not device_token:
        return {"status": "skipped", "reason": "device_token is required", "user_id": user_id}
    return send_fcm_notification(device_token, title, body, data)


@app.task(name="workers.notification.notify_new_inspection")
def notify_new_inspection(inspector_id: str, inspection_id: str, device_token: str | None = None):
    """Уведомить инспектора о новой инспекции."""
    if not _push_enabled():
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
    if not _push_enabled():
        return {"status": "disabled"}
    return send_push_notification.delay(
        user_id=inspector_id,
        title="Инспекция сегодня",
        body=f"Запланирована инспекция на сегодня (ID: {inspection_id[:8]})",
        data={"inspection_id": inspection_id, "type": "inspection_due", "due_date": due_date},
        device_token=device_token,
    ).id
