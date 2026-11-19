from .app import app


@app.task(name="workers.notification.send_push_notification")
def send_push_notification(user_id: str, title: str, body: str, data: dict = None):
    """
    Отправка push-уведомления инспектору.
    В production: интеграция с Firebase Cloud Messaging (FCM).
    """
    print(f"[push-notification] user={user_id}, title={title}, body={body}")
    # TODO: Реализовать отправку через FCM
    return {"status": "sent", "user_id": user_id}


@app.task(name="workers.notification.send_email_notification")
def send_email_notification(to_email: str, subject: str, body: str):
    """
    Отправка email-уведомления.
    В production: интеграция с SMTP или SES.
    """
    print(f"[email-notification] to={to_email}, subject={subject}")
    # TODO: Реализовать отправку через SMTP
    return {"status": "sent", "to": to_email}


@app.task(name="workers.notification.notify_new_inspection")
def notify_new_inspection(inspector_id: str, inspection_id: str):
    """Уведомить инспектора о новом назначении."""
    send_push_notification.delay(
        user_id=inspector_id,
        title="Новая инспекция",
        body=f"Вам назначена новая инспекция (ID: {inspection_id[:8]})",
        data={"inspection_id": inspection_id, "type": "new_inspection"},
    )


@app.task(name="workers.notification.notify_inspection_due")
def notify_inspection_due(inspector_id: str, inspection_id: str, due_date: str):
    """Напоминание о предстоящей инспекции."""
    send_push_notification.delay(
        user_id=inspector_id,
        title="Инспекция сегодня",
        body=f"Запланирована инспекция на сегодня (ID: {inspection_id[:8]})",
        data={"inspection_id": inspection_id, "type": "inspection_due"},
    )
