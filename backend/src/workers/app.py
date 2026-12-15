from celery import Celery
from celery.schedules import crontab
import os

app = Celery("inspectra")

# Читаем конфигурацию из env
REDIS_URL = os.environ.get("REDIS_URL", "redis://localhost:6379/0")
DATABASE_URL = os.environ.get("DATABASE_URL", "postgresql+asyncpg://inspectra:inspectra_pass@localhost:5432/inspectra")

app.conf.update(
    broker_url=REDIS_URL,
    result_backend=REDIS_URL,
    task_serializer="json",
    accept_content=["json"],
    result_serializer="json",
    timezone="Europe/Moscow",
    enable_utc=True,
    worker_prefetch_multiplier=1,
    worker_concurrency=4,
)

# Регистрация задач: пакет src.workers импортирует report_gen и notification.
# celery.schedules.crontab: 0/7 — воскресенье, 1 — понедельник, ..., 4 — четверг.
app.conf.beat_schedule = {
    "weekly-presentation": {
        "task": "workers.report_gen.generate_weekly_presentation",
        "schedule": crontab(hour=9, minute=0, day_of_week=4),  # четверг 09:00 Europe/Moscow
    },
    "monthly-inspector-report": {
        "task": "workers.report_gen.generate_monthly_inspector_reports",
        "schedule": crontab(hour=0, minute=5, day_of_month=1),  # 1-го числа 00:05 Europe/Moscow
    },
}
