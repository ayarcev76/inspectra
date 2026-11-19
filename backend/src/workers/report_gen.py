from .app import app
from datetime import datetime, timedelta


@app.task(name="workers.report_gen.generate_weekly_presentation")
def generate_weekly_presentation():
    """
    Генерация еженедельной презентации каждый четверг.
    Отчётный период: прошлый четверг — текущая среда.
    """
    today = datetime.now()
    # Находим прошлый четверг
    days_since_thursday = (today.weekday() - 3) % 7
    if days_since_thursday == 0:
        days_since_thursday = 7
    week_start = today - timedelta(days=days_since_thursday + 7)
    week_end = week_start + timedelta(days=6)

    print(f"[weekly-report] Генерация за период: {week_start.date()} — {week_end.date()}")

    # Подключаемся к БД и собираем статистику
    import asyncio
    from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
    from sqlalchemy import select, func
    from ..config import settings
    from ..models.inspection import Inspection, InspectionItemAnswer
    from ..models.checklist import ChecklistItem
    from ..core.constants import AnswerStatus

    async def _generate():
        engine = create_async_engine(settings.DATABASE_URL)
        async with engine.begin() as session:
            result = await session.execute(
                select(Inspection)
                .where(
                    Inspection.started_at >= week_start,
                    Inspection.started_at <= week_end,
                )
            )
            inspections = result.scalars().all()

            total = len(inspections)
            completed = sum(1 for i in inspections if i.status in ("completed", "submitted"))

            total_answers = 0
            pass_count = 0
            fail_count = 0

            for inspection in inspections:
                for ic in inspection.checklists:
                    for answer in ic.answers:
                        total_answers += 1
                        if answer.status == AnswerStatus.PASS.value:
                            pass_count += 1
                        elif answer.status == AnswerStatus.FAIL.value:
                            fail_count += 1

            pass_rate = (pass_count / total_answers * 100) if total_answers > 0 else 0

            return {
                "week_start": week_start.isoformat(),
                "week_end": week_end.isoformat(),
                "total_inspections": total,
                "completed_inspections": completed,
                "pass_rate": round(pass_rate, 2),
                "total_answers": total_answers,
                "pass_count": pass_count,
                "fail_count": fail_count,
            }

    stats = asyncio.run(_generate())

    # Генерируем PPTX через python-pptx
    try:
        import pptx
        from pptx import Presentation
        from pptx.util import Inches, Pt
        from pptx.enum.text import PP_ALIGN

        prs = Presentation()

        # Титульный слайд
        slide = prs.slides.add_slide(prs.slide_layouts[0])
        slide.shapes.title.text = "Еженедельный отчёт\nПроизводственная безопасность"
        slide.placeholders[1].text = f"{week_start.date()} — {week_end.date()}\n{today.date()}"

        # Слайд со статистикой
        slide = prs.slides.add_slide(prs.slide_layouts[1])
        slide.shapes.title.text = "Ключевые показатели"

        tb = slide.shapes.add_textbox(Inches(1), Inches(2), Inches(8), Inches(4))
        tf = tb.text_frame
        tf.clear()

        p = tf.add_paragraph()
        p.text = f"Всего инспекций: {stats['total_inspections']}"
        p.font.size = Pt(18)

        p = tf.add_paragraph()
        p.text = f"Завершено: {stats['completed_inspections']}"
        p.font.size = Pt(18)

        p = tf.add_paragraph()
        p.text = f"Процент прохождения: {stats['pass_rate']}%"
        p.font.size = Pt(18)

        p = tf.add_paragraph()
        p.text = f"Нарушений обнаружено: {stats['fail_count']}"
        p.font.size = Pt(18)

        # Сохраняем
        output_path = f"/tmp/weekly_report_{week_start.strftime('%Y%m%d')}.pptx"
        prs.save(output_path)
        print(f"[weekly-report] Презентация сохранена: {output_path}")

        return {"status": "ok", "path": output_path, "stats": stats}

    except Exception as e:
        print(f"[weekly-report] Error generating PPTX: {e}")
        return {"status": "error", "message": str(e)}


@app.task(name="workers.report_gen.generate_monthly_inspector_reports")
def generate_monthly_inspector_reports():
    """
    Генерация ежемесячных отчётов инспекторов.
    За предыдущий календарный месяц.
    """
    today = datetime.now()
    if today.month == 1:
        prev_month = 12
        prev_year = today.year - 1
    else:
        prev_month = today.month - 1
        prev_year = today.year

    print(f"[monthly-report] Генерация отчётов за {prev_month:02d}/{prev_year}")

    import asyncio
    from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
    from sqlalchemy import select, func
    from ..config import settings
    from ..models.inspection import Inspection
    from ..core.constants import AnswerStatus

    async def _generate():
        engine = create_async_engine(settings.DATABASE_URL)
        async with engine.begin() as session:
            start_date = datetime(prev_year, prev_month, 1)
            if prev_month == 12:
                end_date = datetime(prev_year + 1, 1, 1)
            else:
                end_date = datetime(prev_year, prev_month + 1, 1)

            result = await session.execute(
                select(Inspection.primary_inspector_id).distinct()
            )
            inspector_ids = [str(r[0]) for r in result.all()]

            reports = []
            for inspector_id in inspector_ids:
                insp_result = await session.execute(
                    select(Inspection)
                    .where(
                        Inspection.primary_inspector_id == inspector_id,
                        Inspection.started_at >= start_date,
                        Inspection.started_at < end_date,
                    )
                )
                inspections = insp_result.scalars().all()

                total = len(inspections)
                completed = sum(1 for i in inspections if i.status in ("completed", "submitted"))

                total_answers = 0
                pass_count = 0
                fail_count = 0

                for inspection in inspections:
                    for ic in inspection.checklists:
                        for answer in ic.answers:
                            total_answers += 1
                            if answer.status == AnswerStatus.PASS.value:
                                pass_count += 1
                            elif answer.status == AnswerStatus.FAIL.value:
                                fail_count += 1

                pass_rate = (pass_count / total_answers * 100) if total_answers > 0 else 0

                reports.append({
                    "inspector_id": inspector_id,
                    "year": prev_year,
                    "month": prev_month,
                    "total_inspections": total,
                    "completed_inspections": completed,
                    "pass_rate": round(pass_rate, 2),
                })

            return reports

    reports = asyncio.run(_generate())
    print(f"[monthly-report] Сгенерировано отчётов: {len(reports)}")
    return {"status": "ok", "reports_count": len(reports)}
