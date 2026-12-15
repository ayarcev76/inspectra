"""Генерация отчётов: еженедельная презентация и месячные отчёты инспекторов.

Задачи используют async_sessionmaker, явно подгружают связи через selectinload,
закрывают engine и сохраняют результат в MinIO (object key) + запись метаданных
в system_settings. Отчётный период считается в Europe/Moscow и переводится
в naive UTC для сравнения с колонками БД.
"""
import asyncio
import io
import json
import logging
from datetime import datetime, time, timedelta, timezone
from zoneinfo import ZoneInfo

from sqlalchemy import select
from sqlalchemy.ext.asyncio import async_sessionmaker, create_async_engine
from sqlalchemy.orm import selectinload

from .app import app

logger = logging.getLogger(__name__)

MSK = ZoneInfo("Europe/Moscow")
PPTX_MIME = "application/vnd.openxmlformats-officedocument.presentationml.presentation"
JSON_MIME = "application/json"


def weekly_period(now: datetime | None = None) -> tuple[datetime, datetime]:
    """Отчётный период «четверг — среда» в Europe/Moscow.

    Возвращает (start, end_exclusive): последний завершившийся период.
    При запуске в четверг 09:00 это предыдущие четверг 00:00 — четверг 00:00.
    """
    if now is None:
        now = datetime.now(MSK)
    elif now.tzinfo is None:
        now = now.replace(tzinfo=MSK)
    else:
        now = now.astimezone(MSK)

    days_since_wednesday = (now.weekday() - 2) % 7
    if days_since_wednesday == 0:
        days_since_wednesday = 7
    end_date = now.date() - timedelta(days=days_since_wednesday)
    start_date = end_date - timedelta(days=6)

    start = datetime.combine(start_date, time.min, tzinfo=MSK)
    end_exclusive = datetime.combine(end_date + timedelta(days=1), time.min, tzinfo=MSK)
    return start, end_exclusive


def monthly_period(now: datetime | None = None) -> tuple[datetime, datetime]:
    """Предыдущий календарный месяц в Europe/Moscow как (start, end_exclusive)."""
    if now is None:
        now = datetime.now(MSK)
    elif now.tzinfo is None:
        now = now.replace(tzinfo=MSK)
    else:
        now = now.astimezone(MSK)

    first_of_month = datetime(now.year, now.month, 1, tzinfo=MSK)
    end_exclusive = first_of_month
    start = (first_of_month - timedelta(days=1)).replace(day=1)
    return start, end_exclusive


def to_db_naive(dt: datetime) -> datetime:
    """Перевести aware-время в naive UTC, как хранится в колонках БД."""
    return dt.astimezone(timezone.utc).replace(tzinfo=None)


def _score(passed: int, failed: int) -> int:
    from ..core.scoring import calculate_score
    return calculate_score(passed, failed)


async def collect_period_stats(session, start_naive: datetime, end_naive: datetime) -> dict:
    """Собрать статистику по инспекциям, начатым в [start, end)."""
    from ..models.inspection import Inspection, InspectionChecklist
    from ..core.constants import AnswerStatus

    result = await session.execute(
        select(Inspection)
        .options(
            selectinload(Inspection.checklists)
            .selectinload(InspectionChecklist.answers)
        )
        .where(
            Inspection.started_at >= start_naive,
            Inspection.started_at < end_naive,
        )
    )
    inspections = result.scalars().all()

    completed_statuses = {"completed", "submitted"}
    total = len(inspections)
    completed = sum(1 for i in inspections if i.status in completed_statuses)

    total_answers = 0
    pass_count = 0
    fail_count = 0
    na_count = 0

    for inspection in inspections:
        for ic in inspection.checklists:
            for answer in ic.answers:
                total_answers += 1
                if answer.status == AnswerStatus.PASS.value:
                    pass_count += 1
                elif answer.status == AnswerStatus.FAIL.value:
                    fail_count += 1
                elif answer.status == AnswerStatus.NA.value:
                    na_count += 1

    return {
        "total_inspections": total,
        "completed_inspections": completed,
        "pass_rate": _score(pass_count, fail_count),
        "total_answers": total_answers,
        "pass_count": pass_count,
        "fail_count": fail_count,
        "na_count": na_count,
    }


def build_weekly_pptx(stats: dict) -> bytes:
    """Собрать еженедельную презентацию в памяти и вернуть байты PPTX."""
    from pptx import Presentation
    from pptx.util import Inches, Pt

    prs = Presentation()

    slide = prs.slides.add_slide(prs.slide_layouts[0])
    slide.shapes.title.text = "Еженедельный отчёт\nПроизводственная безопасность"
    slide.placeholders[1].text = (
        f"{stats['week_start']} — {stats['week_end']}\n{stats['generated_at']}"
    )

    slide = prs.slides.add_slide(prs.slide_layouts[1])
    slide.shapes.title.text = "Ключевые показатели"

    tb = slide.shapes.add_textbox(Inches(1), Inches(2), Inches(8), Inches(4))
    tf = tb.text_frame
    tf.clear()

    lines = [
        f"Всего инспекций: {stats['total_inspections']}",
        f"Завершено: {stats['completed_inspections']}",
        f"Процент прохождения: {stats['pass_rate']}%",
        f"Нарушений обнаружено: {stats['fail_count']}",
    ]
    for line in lines:
        p = tf.add_paragraph()
        p.text = line
        p.font.size = Pt(18)

    buffer = io.BytesIO()
    prs.save(buffer)
    return buffer.getvalue()


async def _save_report_metadata(key: str, value: dict) -> None:
    """Сохранить/обновить запись о последнем отчёте в system_settings."""
    from sqlalchemy.dialects.postgresql import insert as pg_insert
    from ..models.system_setting import SystemSetting

    engine = create_async_engine(_database_url())
    session_factory = async_sessionmaker(engine, expire_on_commit=False)
    try:
        async with session_factory() as session:
            stmt = (
                pg_insert(SystemSetting)
                .values(key=key, value=value, setting_type="json")
                .on_conflict_do_update(index_elements=["key"], set_={"value": value})
            )
            await session.execute(stmt)
            await session.commit()
    finally:
        await engine.dispose()


def _database_url() -> str:
    from ..config import settings
    return settings.DATABASE_URL


async def generate_weekly_report(start: datetime, end_exclusive: datetime) -> dict:
    """Посчитать статистику, собрать PPTX и загрузить его в MinIO."""
    from ..services.media_service import MediaService

    engine = create_async_engine(_database_url())
    session_factory = async_sessionmaker(engine, expire_on_commit=False)
    try:
        async with session_factory() as session:
            stats = await collect_period_stats(
                session, to_db_naive(start), to_db_naive(end_exclusive)
            )
    finally:
        await engine.dispose()

    stats = {
        "week_start": start.date().isoformat(),
        "week_end": (end_exclusive.date() - timedelta(days=1)).isoformat(),
        "generated_at": datetime.now(MSK).isoformat(timespec="seconds"),
        **stats,
    }

    content = build_weekly_pptx(stats)
    object_name = f"reports/weekly/weekly_report_{start.date():%Y%m%d}.pptx"
    media = MediaService()
    await asyncio.to_thread(media.upload_object, object_name, content, PPTX_MIME)

    await _save_report_metadata(
        "report_latest_weekly",
        {"object_key": object_name, "generated_at": stats["generated_at"], "stats": stats},
    )
    return {"status": "ok", "object_key": object_name, "stats": stats}


@app.task(bind=True, name="workers.report_gen.generate_weekly_presentation", max_retries=2)
def generate_weekly_presentation(self, as_of: str | None = None):
    """Еженедельная презентация: четверг–среда, запуск в четверг 09:00 MSK."""
    now = datetime.fromisoformat(as_of) if as_of else datetime.now(MSK)
    start, end_exclusive = weekly_period(now)
    try:
        return asyncio.run(generate_weekly_report(start, end_exclusive))
    except Exception as exc:
        logger.exception("Не удалось сгенерировать еженедельный отчёт")
        raise self.retry(exc=exc, countdown=300 * (self.request.retries + 1))


async def collect_monthly_reports(start: datetime, end_exclusive: datetime) -> list[dict]:
    """Статистика по каждому инспектору за период."""
    from ..models.inspection import Inspection, InspectionChecklist
    from ..core.constants import AnswerStatus

    engine = create_async_engine(_database_url())
    session_factory = async_sessionmaker(engine, expire_on_commit=False)
    try:
        async with session_factory() as session:
            result = await session.execute(
                select(Inspection)
                .options(
                    selectinload(Inspection.checklists)
                    .selectinload(InspectionChecklist.answers)
                )
                .where(
                    Inspection.started_at >= to_db_naive(start),
                    Inspection.started_at < to_db_naive(end_exclusive),
                )
            )
            inspections = result.scalars().all()
    finally:
        await engine.dispose()

    grouped: dict[str, dict] = {}
    for inspection in inspections:
        inspector_id = str(inspection.primary_inspector_id)
        bucket = grouped.setdefault(
            inspector_id,
            {
                "inspector_id": inspector_id,
                "total_inspections": 0,
                "completed_inspections": 0,
                "total_answers": 0,
                "pass_count": 0,
                "fail_count": 0,
            },
        )
        bucket["total_inspections"] += 1
        if inspection.status in {"completed", "submitted"}:
            bucket["completed_inspections"] += 1
        for ic in inspection.checklists:
            for answer in ic.answers:
                bucket["total_answers"] += 1
                if answer.status == AnswerStatus.PASS.value:
                    bucket["pass_count"] += 1
                elif answer.status == AnswerStatus.FAIL.value:
                    bucket["fail_count"] += 1

    reports = []
    for bucket in grouped.values():
        reports.append(
            {
                **bucket,
                "year": start.year,
                "month": start.month,
                "pass_rate": _score(bucket["pass_count"], bucket["fail_count"]),
            }
        )
    reports.sort(key=lambda r: r["inspector_id"])
    return reports


@app.task(bind=True, name="workers.report_gen.generate_monthly_inspector_reports", max_retries=2)
def generate_monthly_inspector_reports(self, as_of: str | None = None):
    """Ежемесячные отчёты инспекторов за предыдущий календарный месяц."""
    now = datetime.fromisoformat(as_of) if as_of else datetime.now(MSK)
    start, end_exclusive = monthly_period(now)

    async def _build_and_store() -> dict:
        from ..services.media_service import MediaService

        reports = await collect_monthly_reports(start, end_exclusive)
        payload = json.dumps(
            {
                "period_start": start.date().isoformat(),
                "period_end": (end_exclusive.date() - timedelta(days=1)).isoformat(),
                "reports": reports,
            },
            ensure_ascii=False,
        ).encode("utf-8")

        object_name = f"reports/monthly/inspector_reports_{start:%Y_%m}.json"
        media = MediaService()
        await asyncio.to_thread(media.upload_object, object_name, payload, JSON_MIME)
        await _save_report_metadata(
            "report_latest_monthly",
            {
                "object_key": object_name,
                "generated_at": datetime.now(MSK).isoformat(timespec="seconds"),
                "reports_count": len(reports),
                "period_start": start.date().isoformat(),
                "period_end": (end_exclusive.date() - timedelta(days=1)).isoformat(),
            },
        )
        return {"status": "ok", "object_key": object_name, "reports_count": len(reports)}

    try:
        return asyncio.run(_build_and_store())
    except Exception as exc:
        logger.exception("Не удалось сгенерировать месячные отчёты")
        raise self.retry(exc=exc, countdown=300 * (self.request.retries + 1))
