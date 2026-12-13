from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import selectinload
from datetime import datetime, timedelta
from uuid import UUID

from ..models.inspection import (
    Inspection, InspectionChecklist, InspectionItemAnswer, InspectionPhoto,
    ChecklistItem, ChecklistNormativeRef,
)
from ..core.constants import AnswerStatus


class ExportService:
    """Сервис генерации отчётов и экспорта."""

    def __init__(self, db: AsyncSession):
        self.db = db

    async def generate_act(self, inspection_id: str) -> dict:
        """
        Сгенерировать данные для акта проверки.
        Акт содержит все нарушения с комментариями и нормативными ссылками.
        """
        # Eager-load связей, чтобы избежать lazy-load (MissingGreenlet) в async
        stmt = (
            select(Inspection)
            .where(Inspection.id == UUID(inspection_id))
            .options(
                selectinload(Inspection.checklists)
                .selectinload(InspectionChecklist.answers)
            )
        )
        inspection = (await self.db.execute(stmt)).scalar_one_or_none()
        if not inspection:
            raise ValueError("Инспекция не найдена")

        violations = []

        for ic in inspection.checklists:
            answers = await self.db.execute(
                select(InspectionItemAnswer)
                .where(InspectionItemAnswer.inspection_checklist_id == ic.id)
            )
            answer_list = answers.scalars().all()

            for answer in answer_list:
                if answer.status == AnswerStatus.FAIL.value or answer.na_subtype == "no_data":
                    # Получаем пункт
                    item = await self.db.get(ChecklistItem, answer.checklist_item_id)
                    if not item:
                        continue

                    # Получаем нормативные ссылки
                    norm_refs = await self.db.execute(
                        select(ChecklistNormativeRef).where(ChecklistNormativeRef.item_id == item.id)
                    )
                    refs = norm_refs.scalars().all()

                    # Получаем фото
                    photos = await self.db.execute(
                        select(InspectionPhoto).where(InspectionPhoto.answer_id == answer.id)
                    )
                    photo_list = photos.scalars().all()

                    violation = {
                        "item_question": item.question,
                        "comment": answer.comment or "",
                        "category": item.category or "",
                        "normative_refs": [
                            {
                                "doc": ref.normative_doc,
                                "clause": ref.normative_clause,
                                "text": ref.normative_text or "",
                            }
                            for ref in refs
                        ],
                        "photos": [p.file_url for p in photo_list],
                        "safety_rule_id": str(item.flags.safety_rule_id) if item.flags and item.flags.safety_rule_id else None,
                    }
                    violations.append(violation)

        return {
            "inspection_id": str(inspection.id),
            "document_number": f"ACT-{inspection.id.hex[:8].upper()}",
            "generated_at": datetime.utcnow().isoformat(),
            "enterprise": str(inspection.enterprise_id),
            "inspector": str(inspection.primary_inspector_id),
            "date": inspection.started_at.isoformat() if inspection.started_at else "",
            "violations": violations,
            "total_violations": len(violations),
        }

    async def generate_cover_letter(self, inspection_id: str, to_name: str, from_name: str) -> dict:
        """Сгенерировать данные для докладной записки."""
        act_data = await self.generate_act(inspection_id)

        return {
            "inspection_id": inspection_id,
            "to_name": to_name,
            "from_name": from_name,
            "subject": f"Докладная записка по результатам инспекции {act_data['document_number']}",
            "generated_at": datetime.utcnow().isoformat(),
            "violations_summary": act_data["violations"],
            "total_violations": act_data["total_violations"],
        }

    async def get_inspections_stats(self, period_days: int = 30) -> dict:
        """Получить статистику за период."""
        start_date = datetime.utcnow() - timedelta(days=period_days)

        result = await self.db.execute(
            select(Inspection)
            .where(Inspection.started_at >= start_date)
            .options(
                selectinload(Inspection.checklists)
                .selectinload(InspectionChecklist.answers)
            )
        )
        inspections = result.scalars().all()

        total = len(inspections)
        completed = sum(1 for i in inspections if i.status in ("completed", "submitted"))
        pass_count = 0
        fail_count = 0
        na_count = 0

        for inspection in inspections:
            for ic in inspection.checklists:
                for answer in ic.answers:
                    if answer.status == AnswerStatus.PASS.value:
                        pass_count += 1
                    elif answer.status == AnswerStatus.FAIL.value:
                        fail_count += 1
                    elif answer.status == AnswerStatus.NA.value:
                        na_count += 1

        return {
            "period_days": period_days,
            "total_inspections": total,
            "completed_inspections": completed,
            "pass_rate": round(pass_count / (pass_count + fail_count) * 100, 2) if (pass_count + fail_count) > 0 else 0,
            "pass_count": pass_count,
            "fail_count": fail_count,
            "na_count": na_count,
        }
