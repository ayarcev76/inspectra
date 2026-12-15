"""Тесты Celery-задач: регистрация, периоды отчётов и статистика."""
from datetime import datetime, timezone
from uuid import uuid4
from zoneinfo import ZoneInfo

import pytest

from src.workers.app import app
from src.workers.report_gen import (
    MSK,
    build_weekly_pptx,
    collect_period_stats,
    monthly_period,
    to_db_naive,
    weekly_period,
)

from src.models.checklist_type import ChecklistType
from src.models.inspection import Inspection, InspectionChecklist, InspectionItemAnswer


class TestTaskRegistration:
    def test_application_tasks_are_registered(self):
        names = [t for t in app.tasks if not t.startswith("celery.")]
        assert "workers.report_gen.generate_weekly_presentation" in names
        assert "workers.report_gen.generate_monthly_inspector_reports" in names
        assert "workers.notification.send_email_notification" in names
        assert "workers.notification.send_push_notification" in names
        assert "workers.photo_sync.sync_photos" not in names

    def test_beat_schedule_points_to_registered_tasks(self):
        for entry in app.conf.beat_schedule.values():
            assert entry["task"] in app.tasks


class TestPeriods:
    def test_weekly_period_on_thursday(self):
        now = datetime(2026, 12, 17, 9, 0, tzinfo=MSK)  # четверг
        start, end = weekly_period(now)
        assert start.date().isoformat() == "2026-12-10"
        assert end.date().isoformat() == "2026-12-17"
        assert start.weekday() == 3
        assert end.weekday() == 3

    def test_weekly_period_is_seven_days(self):
        start, end = weekly_period(datetime(2026, 12, 17, 9, 0, tzinfo=MSK))
        assert (end - start).days == 7

    def test_weekly_period_naive_input_is_msk(self):
        start, end = weekly_period(datetime(2026, 12, 17, 9, 0))
        assert start.tzinfo == MSK
        assert end.tzinfo == MSK

    def test_monthly_period_january(self):
        start, end = monthly_period(datetime(2026, 1, 5, 12, 0, tzinfo=MSK))
        assert start.date().isoformat() == "2025-12-01"
        assert end.date().isoformat() == "2026-01-01"

    def test_to_db_naive_converts_to_utc(self):
        value = datetime(2026, 12, 17, 9, 0, tzinfo=MSK)
        assert to_db_naive(value) == datetime(2026, 12, 17, 6, 0)
        assert to_db_naive(value).tzinfo is None


class TestWeeklyPptx:
    def test_generates_pptx_bytes(self):
        stats = {
            "week_start": "2026-12-10",
            "week_end": "2026-12-16",
            "generated_at": "2026-12-17T09:00:00+03:00",
            "total_inspections": 2,
            "completed_inspections": 1,
            "pass_rate": 80,
            "total_answers": 6,
            "pass_count": 4,
            "fail_count": 1,
            "na_count": 1,
        }
        data = build_weekly_pptx(stats)
        assert data[:2] == b"PK"
        assert len(data) > 1000


@pytest.fixture
async def inspection_setup(test_session):
    test_session.add(ChecklistType(code="repair", name="Ремонтные работы"))
    await test_session.flush()

    inspection = Inspection(
        enterprise_id=uuid4(),
        primary_inspector_id=uuid4(),
        inspection_no="INSP-WRK-1",
        checklist_types=["repair"],
        status="in_progress",
        started_at=to_db_naive(datetime(2026, 12, 11, 10, 0, tzinfo=MSK)),
    )
    test_session.add(inspection)
    await test_session.flush()

    checklist = InspectionChecklist(
        inspection_id=inspection.id,
        checklist_type_code="repair",
        status="in_progress",
    )
    test_session.add(checklist)
    await test_session.flush()

    for status in ("pass", "pass", "fail", "na"):
        test_session.add(
            InspectionItemAnswer(
                inspection_checklist_id=checklist.id,
                checklist_item_id=uuid4(),
                status=status,
            )
        )
    await test_session.commit()
    return inspection


class TestPeriodStats:
    async def test_collect_stats_counts_answers(self, test_session, inspection_setup):
        start = datetime(2026, 12, 10, tzinfo=MSK)
        end = datetime(2026, 12, 17, tzinfo=MSK)
        stats = await collect_period_stats(test_session, to_db_naive(start), to_db_naive(end))
        assert stats["total_inspections"] == 1
        assert stats["total_answers"] == 4
        assert stats["pass_count"] == 2
        assert stats["fail_count"] == 1
        assert stats["na_count"] == 1
        assert stats["pass_rate"] == 67

    async def test_collect_stats_excludes_other_periods(self, test_session, inspection_setup):
        start = datetime(2026, 11, 1, tzinfo=MSK)
        end = datetime(2026, 11, 8, tzinfo=MSK)
        stats = await collect_period_stats(test_session, to_db_naive(start), to_db_naive(end))
        assert stats["total_inspections"] == 0
        assert stats["pass_rate"] == 0


class TestNotifications:
    def test_notifications_disabled_by_default(self):
        from src.workers.notification import send_email_notification, send_push_notification

        assert send_email_notification.run("a@b.c", "s", "b")["status"] == "disabled"
        assert send_push_notification.run("user", "t", "b")["status"] == "disabled"
