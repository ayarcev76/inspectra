"""Формирование отчёта о проведённой инспекции в форматах DOCX и PDF.

Отчёт строится по единому DTO (`build_inspection_report_data`), из которого
затем собираются оба документа. Доступен только для инспекций в статусах
«Завершена» и «Архив»; содержит реестр выявленных нарушений и фотоотчёт.
"""
from __future__ import annotations

import asyncio
import base64
import html
import io
import logging
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
from uuid import UUID
from zoneinfo import ZoneInfo

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from ..core.scoring import calculate_score, effective_outcome, is_violation_status
from ..models.checklist import (
    Checklist,
    ChecklistItem,
    ChecklistSection,
)
from ..models.checklist_type import ChecklistType
from ..models.inspection import (
    Enterprise,
    Inspection,
    InspectionChecklist,
    InspectionItemAnswer,
    SubDepartment,
)
from ..models.organization import ContractorOrganization, Organization
from ..models.user import User

logger = logging.getLogger(__name__)

MSK = ZoneInfo("Europe/Moscow")

ASSETS_DIR = Path(__file__).resolve().parents[1] / "assets" / "reports"
LOGO_PATH = ASSETS_DIR / "logo.png"

REPORT_ALLOWED_STATUSES = {"completed", "archived"}

STATUS_LABELS = {
    "draft": "Черновик",
    "in_progress": "В работе",
    "completed": "Завершена",
    "archived": "Архив",
}

CHECKLIST_TYPE_LABELS = {
    "repair": "Ремонтное",
    "hot_work": "Открытый огонь",
    "work_at_height": "На высоте",
    "gas_dangerous": "Газоопасные",
    "earth_work": "Земляные работы",
    "lifting": "Грузоподъёмные",
    "electrical": "Электробезопасность",
    "workspace": "Рабочее место",
}

WORK_PERMIT_LABELS = {
    "repair": "Ремонтные работы",
    "hot_work": "Огневые работы",
    "gas_dangerous": "Газоопасные работы",
    "work_at_height": "Работы на высоте",
    "earth_work": "Земляные работы",
    "lifting": "Погрузочно-разгрузочные работы",
    "electrical": "Электромонтажные работы",
    "workspace": "Рабочее место",
}


def _enum_value(value: Any) -> Any:
    return value.value if hasattr(value, "value") else value


def _format_datetime(value: datetime | None) -> str:
    """Отформатировать время из БД (naive UTC) в Europe/Moscow."""
    if value is None:
        return "—"
    if value.tzinfo is None:
        value = value.replace(tzinfo=timezone.utc)
    return value.astimezone(MSK).strftime("%d.%m.%Y %H:%M")


def _format_date(value: Any) -> str:
    if value is None:
        return "—"
    if isinstance(value, datetime):
        return _format_datetime(value)
    return value.strftime("%d.%m.%Y")


def _format_period(started_at: datetime | None, completed_at: datetime | None) -> str:
    if not started_at and not completed_at:
        return "—"
    if started_at and completed_at:
        return f"{_format_datetime(started_at)} — {_format_datetime(completed_at)}"
    return _format_datetime(started_at or completed_at)


async def _resolve_template(db: AsyncSession, ic: InspectionChecklist) -> Checklist | None:
    """Шаблон, зафиксированный в инспекции (или последний по типу для старых записей)."""
    if ic.checklist_id:
        template = await db.get(Checklist, ic.checklist_id)
        if template:
            return template
    stmt = (
        select(Checklist)
        .where(Checklist.type_code == ic.checklist_type_code)
        .order_by(Checklist.version.desc())
        .limit(1)
    )
    return (await db.execute(stmt)).scalar_one_or_none()


async def _load_department_path(db: AsyncSession, department_id: UUID | None) -> list[str]:
    path: list[str] = []
    seen: set = set()
    while department_id and department_id not in seen:
        seen.add(department_id)
        dept = await db.get(SubDepartment, department_id)
        if not dept:
            break
        path.append(dept.name)
        department_id = dept.parent_id
    path.reverse()
    return path


async def _load_template_sections(db: AsyncSession, template_id: UUID) -> list[ChecklistSection]:
    stmt = (
        select(ChecklistSection)
        .where(ChecklistSection.checklist_id == template_id)
        .options(
            selectinload(ChecklistSection.items).selectinload(ChecklistItem.normative_refs),
            selectinload(ChecklistSection.items).selectinload(ChecklistItem.flags),
        )
        .order_by(ChecklistSection.order_index)
    )
    return list((await db.execute(stmt)).scalars().all())


def _violation_status_label(status: Any, na_subtype: Any) -> str:
    status_value = _enum_value(status)
    subtype_value = _enum_value(na_subtype)
    if status_value == "na" and subtype_value == "no_data":
        return "Не применимо — нет данных"
    return "Не соответствует"


def _violation_flags_text(flags: dict | None) -> str:
    if not flags:
        return ""
    parts = []
    if flags.get("gross_violation"):
        parts.append("Грубое нарушение")
    if flags.get("stop_work"):
        parts.append("Требуется остановка работ")
    return " · ".join(parts)


async def build_inspection_report_data(db: AsyncSession, inspection_id: UUID) -> dict:
    """Собрать данные отчёта по инспекции."""
    stmt = (
        select(Inspection)
        .where(Inspection.id == inspection_id)
        .options(
            selectinload(Inspection.checklists)
            .selectinload(InspectionChecklist.answers)
            .selectinload(InspectionItemAnswer.photos),
            selectinload(Inspection.work_permits),
        )
    )
    inspection = (await db.execute(stmt)).scalar_one_or_none()
    if inspection is None:
        raise ValueError("Инспекция не найдена")

    enterprise = (
        await db.get(Enterprise, inspection.enterprise_id)
        if inspection.enterprise_id
        else None
    )
    organization_name = ""
    organization_id = getattr(inspection, "organization_id", None) or (
        enterprise.organization_id if enterprise else None
    )
    if organization_id:
        organization = await db.get(Organization, organization_id)
        organization_name = organization.name if organization else ""

    department_path = await _load_department_path(db, inspection.department_id)

    contractor_name = ""
    if inspection.contractor_organization_id:
        contractor = await db.get(ContractorOrganization, inspection.contractor_organization_id)
        contractor_name = contractor.name if contractor else ""

    inspector_ids = [
        uid
        for uid in (
            inspection.primary_inspector_id,
            inspection.secondary_inspector_id,
        )
        if uid
    ]
    inspector_names: dict = {}
    if inspector_ids:
        rows = await db.execute(
            select(User.id, User.full_name).where(User.id.in_(inspector_ids))
        )
        inspector_names = {row[0]: row[1] for row in rows.all()}

    primary_inspector_name = inspector_names.get(inspection.primary_inspector_id) or "—"
    secondary_inspector_name = (
        inspector_names.get(inspection.secondary_inspector_id, "")
        if inspection.secondary_inspector_id
        else ""
    )

    checklist_codes = {
        _enum_value(ic.checklist_type_code) for ic in inspection.checklists
    }
    type_names: dict[str, str] = {}
    if checklist_codes:
        rows = await db.execute(
            select(ChecklistType.code, ChecklistType.name).where(
                ChecklistType.code.in_(checklist_codes)
            )
        )
        type_names = {row[0]: row[1] for row in rows.all()}

    total_answers = 0
    passed_count = 0
    scoring_failed_count = 0
    violations_count = 0
    na_count = 0
    violations: list[dict] = []

    for ic in inspection.checklists:
        template = await _resolve_template(db, ic)
        type_code = _enum_value(ic.checklist_type_code)
        checklist_name = (
            (template.name if template else None)
            or type_names.get(type_code)
            or CHECKLIST_TYPE_LABELS.get(type_code)
            or type_code
        )

        item_info: dict = {}
        if template is not None:
            sections = await _load_template_sections(db, template.id)
            for sec_idx, section in enumerate(sections, start=1):
                sorted_items = sorted(
                    section.items or [],
                    key=lambda it: (it.order_index if it.order_index is not None else 0, str(it.id)),
                )
                for item_idx, item in enumerate(sorted_items, start=1):
                    refs = sorted(
                        item.normative_refs or [],
                        key=lambda r: (r.normative_doc or "", r.normative_clause or ""),
                    )
                    flags = None
                    if item.flags:
                        flags = {
                            "gross_violation": bool(item.flags.gross_violation),
                            "stop_work": bool(item.flags.stop_work),
                        }
                    item_info[item.id] = {
                        "section_name": section.name or "",
                        "number": f"{sec_idx}.{item_idx}",
                        "order": (sec_idx, item_idx),
                        "question": item.question or "",
                        "normative_refs": [
                            {
                                "doc": r.normative_doc or "",
                                "clause": r.normative_clause or "",
                                "text": r.normative_text or "",
                            }
                            for r in refs
                        ],
                        "flags": flags,
                    }

        sorted_answers = sorted(
            ic.answers or [],
            key=lambda a: (
                item_info.get(a.checklist_item_id, {}).get("order", (10**6, 10**6)),
                str(a.id),
            ),
        )

        for answer in sorted_answers:
            total_answers += 1
            status_value = _enum_value(answer.status)
            subtype_value = _enum_value(answer.na_subtype)
            outcome = effective_outcome(status_value, subtype_value)
            if outcome == "pass":
                passed_count += 1
            elif outcome == "fail":
                # Для оценки «Не применимо — Нет данных» считается как «Нет».
                scoring_failed_count += 1
            if status_value == "na":
                na_count += 1

            # В список нарушений попадает только ответ «Нет»: «Не применимо —
            # Нет данных» учитывается в оценке, но нарушением не выводится.
            if not is_violation_status(status_value):
                continue

            violations_count += 1

            info = item_info.get(answer.checklist_item_id, {})
            photos = [
                {"id": str(p.id), "file_url": p.file_url, "image": None}
                for p in sorted(
                    answer.photos or [],
                    key=lambda p: (
                        getattr(p, "created_at", None) or datetime.min,
                        str(p.id),
                    ),
                )
            ]
            flags = info.get("flags")
            violations.append(
                {
                    "checklist_name": checklist_name,
                    "section_name": info.get("section_name", ""),
                    "item_number": info.get("number", ""),
                    "question": info.get("question") or str(answer.checklist_item_id),
                    "status": status_value,
                    "status_label": _violation_status_label(
                        status_value, subtype_value
                    ),
                    "comment": (answer.comment or "").strip(),
                    "normative_refs": info.get("normative_refs", []),
                    "is_auto": bool(answer.is_auto),
                    "flags": flags or {},
                    "flags_text": _violation_flags_text(flags),
                    "photos": photos,
                }
            )

    score = inspection.score
    if score is None:
        score = calculate_score(passed_count, scoring_failed_count)

    work_permits = []
    for wp in sorted(
        getattr(inspection, "work_permits", None) or [],
        key=lambda w: str(w.checklist_type_code),
    ):
        code = _enum_value(wp.checklist_type_code)
        work_permits.append(
            {
                "type_code": code,
                "type_label": type_names.get(code)
                or WORK_PERMIT_LABELS.get(code)
                or CHECKLIST_TYPE_LABELS.get(code)
                or code,
                "permit_number": wp.permit_number
                if not wp.is_absent
                else "Не представлен",
                "permit_issued_at": "—"
                if wp.is_absent or not wp.permit_issued_at
                else _format_date(wp.permit_issued_at),
                "status_label": "Отсутствует" if wp.is_absent else "Представлен",
            }
        )

    status_value = _enum_value(inspection.status)
    return {
        "inspection_id": str(inspection.id),
        "inspection_no": inspection.inspection_no or "",
        "status": status_value,
        "status_label": STATUS_LABELS.get(status_value, str(status_value or "")),
        "organization_name": organization_name,
        "enterprise_name": enterprise.name if enterprise else "—",
        "department_name": " / ".join(department_path) if department_path else "",
        "workplace": (inspection.workplace or "").strip(),
        "contractor_name": contractor_name,
        "inspector_name": primary_inspector_name,
        "secondary_inspector_name": secondary_inspector_name,
        "period_label": _format_period(
            inspection.started_at, inspection.completed_at
        ),
        "started_at_label": _format_datetime(inspection.started_at),
        "completed_at_label": _format_datetime(inspection.completed_at),
        "generated_at_label": datetime.now(MSK).strftime("%d.%m.%Y %H:%M"),
        "score": score,
        "summary": {
            "total_answers": total_answers,
            "passed_count": passed_count,
            "violations_count": violations_count,
            "na_count": na_count,
        },
        "work_permits": work_permits,
        "violations": violations,
        "has_violations": bool(violations),
    }


def normalize_image_bytes(data: bytes, max_side: int = 1400) -> bytes:
    """Привести изображение к JPEG разумного размера для встраивания в отчёт."""
    from PIL import Image, ImageOps

    with Image.open(io.BytesIO(data)) as img:
        img = ImageOps.exif_transpose(img)
        if img.mode in ("RGBA", "LA", "P"):
            img = img.convert("RGBA")
            background = Image.new("RGB", img.size, (255, 255, 255))
            background.paste(img, mask=img.split()[-1])
            img = background
        else:
            img = img.convert("RGB")
        img.thumbnail((max_side, max_side))
        out = io.BytesIO()
        img.save(out, format="JPEG", quality=82, optimize=True)
        return out.getvalue()


async def prepare_report_photos(data: dict) -> None:
    """Скачать фотографии нарушений из MinIO и подготовить их к вставке."""
    all_photos = [
        photo
        for violation in data.get("violations", [])
        for photo in violation.get("photos", [])
    ]
    if not all_photos:
        return

    from .media_service import MediaService

    try:
        media = MediaService()
    except Exception:
        logger.exception("Не удалось инициализировать хранилище для фотоотчёта")
        return

    def _load(file_url: str) -> bytes:
        raw, _ = media.download_photo(file_url)
        return normalize_image_bytes(raw)

    for photo in all_photos:
        try:
            photo["image"] = await asyncio.to_thread(_load, photo["file_url"])
        except Exception:
            logger.warning(
                "Не удалось загрузить фото %s для отчёта", photo.get("id")
            )
            photo["image"] = None


def _logo_bytes() -> bytes | None:
    try:
        return LOGO_PATH.read_bytes()
    except OSError:
        return None


def _normative_text(normative_refs: list[dict]) -> str:
    lines = []
    for ref in normative_refs or []:
        doc = (ref.get("doc") or "").strip()
        clause = (ref.get("clause") or "").strip()
        text = (ref.get("text") or "").strip()
        head = ", ".join(part for part in (doc, f"п. {clause}" if clause else "") if part)
        line = f"{head} — {text}" if text else head
        if line:
            lines.append(line)
    return "\n".join(lines) if lines else "—"


# ── DOCX ──────────────────────────────────────────────────────────────────


def _docx_add_field(paragraph, field_name: str) -> None:
    from docx.oxml import OxmlElement
    from docx.oxml.ns import qn

    run = paragraph.add_run()
    begin = OxmlElement("w:fldChar")
    begin.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = f" {field_name} "
    end = OxmlElement("w:fldChar")
    end.set(qn("w:fldCharType"), "end")
    run._r.append(begin)
    run._r.append(instr)
    run._r.append(end)


def _docx_shade_cell(cell, fill: str) -> None:
    from docx.oxml import OxmlElement
    from docx.oxml.ns import qn

    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), fill)
    tc_pr.append(shd)


def _docx_repeat_header(row) -> None:
    from docx.oxml import OxmlElement
    from docx.oxml.ns import qn

    tr_pr = row._tr.get_or_add_trPr()
    header = OxmlElement("w:tblHeader")
    header.set(qn("w:val"), "true")
    tr_pr.append(header)


def _docx_set_cell_width(cell, width_cm: float) -> None:
    from docx.shared import Cm

    cell.width = Cm(width_cm)


def _docx_heading(doc, text: str, size: int = 12, space_before: int = 10, space_after: int = 4):
    from docx.shared import Pt, RGBColor

    paragraph = doc.add_paragraph()
    paragraph.paragraph_format.space_before = Pt(space_before)
    paragraph.paragraph_format.space_after = Pt(space_after)
    run = paragraph.add_run(text)
    run.bold = True
    run.font.size = Pt(size)
    run.font.color.rgb = RGBColor(0x1E, 0x3A, 0x5F)
    return paragraph


def _docx_cell_text(cell, text: str, *, bold: bool = False, size: float | None = None) -> None:
    from docx.shared import Pt

    paragraph = cell.paragraphs[0]
    paragraph.paragraph_format.space_after = Pt(0)
    run = paragraph.add_run(text)
    run.bold = bold
    if size:
        run.font.size = Pt(size)


def render_report_docx(data: dict) -> bytes:
    """Собрать DOCX-отчёт и вернуть байты файла."""
    from docx import Document
    from docx.enum.section import WD_ORIENT
    from docx.enum.table import WD_TABLE_ALIGNMENT
    from docx.enum.text import WD_ALIGN_PARAGRAPH
    from docx.shared import Cm, Pt, RGBColor
    from PIL import Image as PILImage

    doc = Document()
    section = doc.sections[0]
    section.orientation = WD_ORIENT.PORTRAIT
    section.page_width = Cm(21.0)
    section.page_height = Cm(29.7)
    for attr in ("left_margin", "right_margin", "top_margin", "bottom_margin"):
        setattr(section, attr, Cm(1.5))

    normal = doc.styles["Normal"]
    normal.font.name = "Arial"
    normal.font.size = Pt(10)

    doc.core_properties.title = (
        f"Отчёт о проведённой инспекции {data.get('inspection_no', '')}".strip()
    )
    doc.core_properties.author = "Inspectra"

    # Колонтитул с номером страницы
    footer_paragraph = section.footer.paragraphs[0]
    footer_paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    footer_run = footer_paragraph.add_run(
        f"Inspectra · {data.get('inspection_no', '')} · стр. "
    )
    footer_run.font.size = Pt(8)
    footer_run.font.color.rgb = RGBColor(0x64, 0x74, 0x8B)
    _docx_add_field(footer_paragraph, "PAGE")

    # Логотип и заголовок
    logo = _logo_bytes()
    if logo:
        logo_paragraph = doc.add_paragraph()
        logo_paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
        logo_paragraph.add_run().add_picture(io.BytesIO(logo), width=Cm(6.5))

    title = doc.add_paragraph()
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    title_run = title.add_run("ОТЧЁТ О ПРОВЕДЁННОЙ ИНСПЕКЦИИ")
    title_run.bold = True
    title_run.font.size = Pt(15)
    title_run.font.color.rgb = RGBColor(0x1E, 0x3A, 0x5F)

    subtitle = doc.add_paragraph()
    subtitle.alignment = WD_ALIGN_PARAGRAPH.CENTER
    subtitle_run = subtitle.add_run(
        f"№ {data.get('inspection_no', '—')} от {data.get('generated_at_label', '')}"
    )
    subtitle_run.font.size = Pt(10)
    subtitle_run.font.color.rgb = RGBColor(0x47, 0x55, 0x69)

    # Реквизиты
    _docx_heading(doc, "Общие сведения")

    meta_rows: list[tuple[str, str]] = [
        ("Номер инспекции", data.get("inspection_no") or "—"),
        ("Статус", data.get("status_label") or "—"),
        ("Период проведения", data.get("period_label") or "—"),
    ]
    if data.get("organization_name"):
        meta_rows.append(("Организация", data["organization_name"]))
    meta_rows.append(("Предприятие", data.get("enterprise_name") or "—"))
    if data.get("department_name"):
        meta_rows.append(("Подразделение", data["department_name"]))
    if data.get("workplace"):
        meta_rows.append(("Место производства работ", data["workplace"]))
    if data.get("contractor_name"):
        meta_rows.append(("Подрядная организация", data["contractor_name"]))
    meta_rows.append(("Инспектор", data.get("inspector_name") or "—"))
    if data.get("secondary_inspector_name"):
        meta_rows.append(("Второй инспектор", data["secondary_inspector_name"]))

    meta_table = doc.add_table(rows=len(meta_rows), cols=2)
    meta_table.alignment = WD_TABLE_ALIGNMENT.CENTER
    meta_table.style = "Table Grid"
    meta_table.autofit = False
    for idx, (label, value) in enumerate(meta_rows):
        label_cell, value_cell = meta_table.rows[idx].cells
        _docx_set_cell_width(label_cell, 5.2)
        _docx_set_cell_width(value_cell, 12.8)
        _docx_cell_text(label_cell, label, bold=True)
        _docx_shade_cell(label_cell, "F1F5F9")
        _docx_cell_text(value_cell, value or "—")

    # Сводка
    _docx_heading(doc, "Итоговые показатели")
    summary = data.get("summary", {})
    summary_rows = [
        ("Всего пунктов", str(summary.get("total_answers", 0))),
        ("Соответствует", str(summary.get("passed_count", 0))),
        ("Выявлено нарушений", str(summary.get("violations_count", 0))),
        ("Ответов «Не применимо»", str(summary.get("na_count", 0))),
        ("Оценка", f"{data.get('score', 0)}%"),
    ]
    summary_table = doc.add_table(rows=len(summary_rows) + 1, cols=2)
    summary_table.alignment = WD_TABLE_ALIGNMENT.CENTER
    summary_table.style = "Table Grid"
    summary_table.autofit = False
    header_cells = summary_table.rows[0].cells
    for cell, text in zip(header_cells, ("Показатель", "Значение")):
        _docx_cell_text(cell, text, bold=True)
        _docx_shade_cell(cell, "DBEAFE")
    _docx_set_cell_width(header_cells[0], 12.0)
    _docx_set_cell_width(header_cells[1], 6.0)
    for idx, (label, value) in enumerate(summary_rows, start=1):
        cells = summary_table.rows[idx].cells
        _docx_cell_text(cells[0], label, bold=True)
        _docx_shade_cell(cells[0], "F1F5F9")
        _docx_cell_text(cells[1], value)

    # Наряды-допуски
    work_permits = data.get("work_permits") or []
    if work_permits:
        _docx_heading(doc, "Наряды-допуски")
        wp_table = doc.add_table(rows=len(work_permits) + 1, cols=4)
        wp_table.alignment = WD_TABLE_ALIGNMENT.CENTER
        wp_table.style = "Table Grid"
        wp_table.autofit = False
        headers = ("Вид работ", "Номер наряда-допуска", "Дата выдачи", "Статус")
        widths = (5.5, 5.0, 3.2, 4.3)
        header_row = wp_table.rows[0]
        _docx_repeat_header(header_row)
        for cell, text, width in zip(header_row.cells, headers, widths):
            _docx_set_cell_width(cell, width)
            _docx_cell_text(cell, text, bold=True)
            _docx_shade_cell(cell, "DBEAFE")
        for idx, wp in enumerate(work_permits, start=1):
            cells = wp_table.rows[idx].cells
            values = (
                wp.get("type_label") or "—",
                wp.get("permit_number") or "—",
                wp.get("permit_issued_at") or "—",
                wp.get("status_label") or "—",
            )
            for cell, text, width in zip(cells, values, widths):
                _docx_set_cell_width(cell, width)
                _docx_cell_text(cell, text)

    # Реестр нарушений
    _docx_heading(doc, "Реестр выявленных нарушений")
    violations = data.get("violations") or []
    if not violations:
        doc.add_paragraph("Нарушений не выявлено.")
    else:
        table = doc.add_table(rows=len(violations) + 1, cols=4)
        table.alignment = WD_TABLE_ALIGNMENT.CENTER
        table.style = "Table Grid"
        table.autofit = False
        headers = ("№", "Пункт / чек-лист", "Нормативные требования", "Комментарий")
        widths = (0.9, 7.0, 5.4, 4.7)
        header_row = table.rows[0]
        _docx_repeat_header(header_row)
        for cell, text, width in zip(header_row.cells, headers, widths):
            _docx_set_cell_width(cell, width)
            _docx_cell_text(cell, text, bold=True)
            _docx_shade_cell(cell, "DBEAFE")

        for idx, violation in enumerate(violations, start=1):
            cells = table.rows[idx].cells
            for cell, width in zip(cells, widths):
                _docx_set_cell_width(cell, width)

            _docx_cell_text(cells[0], str(idx), bold=True)

            p = cells[1].paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            checklist_run = p.add_run(f"{violation.get('checklist_name', '')}\n")
            checklist_run.bold = True
            if violation.get("item_number"):
                p.add_run(f"Пункт {violation['item_number']}. ")
            p.add_run(violation.get("question") or "—")
            if violation.get("status_label") == "Не применимо — нет данных":
                status_p = cells[1].add_paragraph()
                status_run = status_p.add_run(
                    f"Ответ: {violation['status_label']}"
                )
                status_run.italic = True
                status_run.font.size = Pt(8)
            if violation.get("flags_text"):
                flags_p = cells[1].add_paragraph()
                flags_run = flags_p.add_run(violation["flags_text"])
                flags_run.bold = True
                flags_run.font.size = Pt(8)
                flags_run.font.color.rgb = RGBColor(0xB9, 0x1C, 0x1C)

            _docx_cell_text(
                cells[2], _normative_text(violation.get("normative_refs") or [])
            )
            _docx_cell_text(cells[3], violation.get("comment") or "—")

    # Подписи
    _docx_heading(doc, "Подписи")
    signature_lines = [
        f"Инспектор: ____________________ / {data.get('inspector_name') or '—'} /",
    ]
    if data.get("secondary_inspector_name"):
        signature_lines.append(
            f"Второй инспектор: ____________________ / {data['secondary_inspector_name']} /"
        )
    signature_lines.append(
        "Представитель предприятия: ____________________ / ____________________ /"
    )
    if data.get("contractor_name"):
        signature_lines.append(
            f"Представитель подрядной организации ({data['contractor_name']}): "
            "____________________ / ____________________ /"
        )
    signature_lines.append(
        f"Дата составления: {data.get('generated_at_label', '')}"
    )
    for line in signature_lines:
        signature_paragraph = doc.add_paragraph()
        signature_paragraph.paragraph_format.space_before = Pt(6)
        signature_paragraph.paragraph_format.space_after = Pt(0)
        signature_paragraph.add_run(line)

    # Фотоотчёт
    photos = [
        (violation, photo)
        for violation in violations
        for photo in violation.get("photos", [])
        if photo.get("image")
    ]
    if photos:
        doc.add_page_break()
        _docx_heading(doc, "ФОТООТЧЁТ", size=13, space_before=0)
        photo_number = 0
        for violation, photo in photos:
            photo_number += 1
            caption = doc.add_paragraph()
            caption.paragraph_format.space_before = Pt(8)
            caption.paragraph_format.space_after = Pt(3)
            caption_run = caption.add_run(
                f"Фото {photo_number}. {violation.get('checklist_name', '')}"
                + (
                    f", пункт {violation['item_number']}"
                    if violation.get("item_number")
                    else ""
                )
                + f": {violation.get('question') or '—'}"
            )
            caption_run.bold = True
            if violation.get("comment"):
                comment_paragraph = doc.add_paragraph()
                comment_paragraph.paragraph_format.space_after = Pt(3)
                comment_run = comment_paragraph.add_run(
                    f"Комментарий: {violation['comment']}"
                )
                comment_run.font.size = Pt(9)

            try:
                with PILImage.open(io.BytesIO(photo["image"])) as img:
                    width_px, height_px = img.size
                width_cm = min(15.5, 11.5 * (width_px / max(height_px, 1)))
                picture_paragraph = doc.add_paragraph()
                picture_paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
                picture_paragraph.add_run().add_picture(
                    io.BytesIO(photo["image"]), width=Cm(width_cm)
                )
            except Exception:
                doc.add_paragraph("Не удалось вставить изображение.")

    buffer = io.BytesIO()
    doc.save(buffer)
    return buffer.getvalue()


# ── PDF ──────────────────────────────────────────────────────────────────


def _esc(value: Any) -> str:
    return html.escape(str(value if value is not None else ""))


def _html_multiline(value: str) -> str:
    return "<br>".join(_esc(line) for line in str(value).splitlines() or [""])


def _build_report_html(data: dict) -> str:
    logo = _logo_bytes()
    logo_html = ""
    if logo:
        encoded = base64.b64encode(logo).decode("ascii")
        logo_html = (
            f'<img class="logo" src="data:image/png;base64,{encoded}" alt="Inspectra">'
        )

    meta_rows: list[tuple[str, str]] = [
        ("Номер инспекции", data.get("inspection_no") or "—"),
        ("Статус", data.get("status_label") or "—"),
        ("Период проведения", data.get("period_label") or "—"),
    ]
    if data.get("organization_name"):
        meta_rows.append(("Организация", data["organization_name"]))
    meta_rows.append(("Предприятие", data.get("enterprise_name") or "—"))
    if data.get("department_name"):
        meta_rows.append(("Подразделение", data["department_name"]))
    if data.get("workplace"):
        meta_rows.append(("Место производства работ", data["workplace"]))
    if data.get("contractor_name"):
        meta_rows.append(("Подрядная организация", data["contractor_name"]))
    meta_rows.append(("Инспектор", data.get("inspector_name") or "—"))
    if data.get("secondary_inspector_name"):
        meta_rows.append(("Второй инспектор", data["secondary_inspector_name"]))
    meta_html = "".join(
        f"<tr><th>{_esc(label)}</th><td>{_esc(value)}</td></tr>"
        for label, value in meta_rows
    )

    summary = data.get("summary", {})
    summary_rows = [
        ("Всего пунктов", summary.get("total_answers", 0)),
        ("Соответствует", summary.get("passed_count", 0)),
        ("Выявлено нарушений", summary.get("violations_count", 0)),
        ("Ответов «Не применимо»", summary.get("na_count", 0)),
        ("Оценка", f"{data.get('score', 0)}%"),
    ]
    summary_html = "".join(
        f"<tr><th>{_esc(label)}</th><td>{_esc(value)}</td></tr>"
        for label, value in summary_rows
    )

    work_permits = data.get("work_permits") or []
    work_permits_html = ""
    if work_permits:
        rows = "".join(
            "<tr>"
            f"<td>{_esc(wp.get('type_label') or '—')}</td>"
            f"<td>{_esc(wp.get('permit_number') or '—')}</td>"
            f"<td>{_esc(wp.get('permit_issued_at') or '—')}</td>"
            f"<td>{_esc(wp.get('status_label') or '—')}</td>"
            "</tr>"
            for wp in work_permits
        )
        work_permits_html = f"""
        <h2>Наряды-допуски</h2>
        <table class="grid">
          <thead><tr>
            <th>Вид работ</th><th>Номер наряда-допуска</th>
            <th>Дата выдачи</th><th>Статус</th>
          </tr></thead>
          <tbody>{rows}</tbody>
        </table>
        """

    violations = data.get("violations") or []
    if not violations:
        violations_html = '<p class="empty">Нарушений не выявлено.</p>'
    else:
        rows = []
        for idx, violation in enumerate(violations, start=1):
            item_html = (
                f'<div class="violation-checklist">{_esc(violation.get("checklist_name") or "")}</div>'
            )
            question = violation.get("question") or "—"
            if violation.get("item_number"):
                item_html += f'<div><strong>Пункт {_esc(violation["item_number"])}.</strong> {_esc(question)}</div>'
            else:
                item_html += f"<div>{_esc(question)}</div>"
            if violation.get("status_label") == "Не применимо — нет данных":
                item_html += f'<div class="muted">{_esc(violation["status_label"])}</div>'
            if violation.get("flags_text"):
                item_html += f'<div class="flag">{_esc(violation["flags_text"])}</div>'
            rows.append(
                "<tr>"
                f'<td class="num"><strong>{idx}</strong></td>'
                f"<td>{item_html}</td>"
                f"<td>{_html_multiline(_normative_text(violation.get('normative_refs') or []))}</td>"
                f"<td>{_html_multiline(violation.get('comment') or '—')}</td>"
                "</tr>"
            )
        violations_html = f"""
        <table class="grid violations">
          <thead><tr>
            <th class="num">№</th>
            <th>Пункт / чек-лист</th>
            <th>Нормативные требования</th>
            <th>Комментарий</th>
          </tr></thead>
          <tbody>{''.join(rows)}</tbody>
        </table>
        """

    signature_lines = [
        f"Инспектор: ____________________ / {data.get('inspector_name') or '—'} /",
    ]
    if data.get("secondary_inspector_name"):
        signature_lines.append(
            f"Второй инспектор: ____________________ / {data['secondary_inspector_name']} /"
        )
    signature_lines.append(
        "Представитель предприятия: ____________________ / ____________________ /"
    )
    if data.get("contractor_name"):
        signature_lines.append(
            f"Представитель подрядной организации ({data['contractor_name']}): "
            "____________________ / ____________________ /"
        )
    signature_lines.append(
        f"Дата составления: {data.get('generated_at_label', '')}"
    )
    signatures_html = "".join(
        f'<div class="signature-line">{_esc(line)}</div>' for line in signature_lines
    )

    photos = [
        (violation, photo)
        for violation in violations
        for photo in violation.get("photos", [])
        if photo.get("image")
    ]
    photos_html = ""
    if photos:
        blocks = []
        for photo_number, (violation, photo) in enumerate(photos, start=1):
            encoded = base64.b64encode(photo["image"]).decode("ascii")
            caption = (
                f"Фото {photo_number}. {violation.get('checklist_name') or ''}"
                + (
                    f", пункт {violation['item_number']}"
                    if violation.get("item_number")
                    else ""
                )
                + f": {violation.get('question') or '—'}"
            )
            comment_html = (
                f'<div class="photo-comment">Комментарий: {_esc(violation["comment"])}</div>'
                if violation.get("comment")
                else ""
            )
            blocks.append(
                f"""
                <div class="photo-block">
                  <div class="photo-caption">{_esc(caption)}</div>
                  {comment_html}
                  <img class="photo" src="data:image/jpeg;base64,{encoded}" alt="Фото {photo_number}">
                </div>
                """
            )
        photos_html = f"""
        <div class="page-break"></div>
        <h2>ФОТООТЧЁТ</h2>
        {''.join(blocks)}
        """

    title_no = _esc(data.get("inspection_no") or "—")
    generated = _esc(data.get("generated_at_label") or "")

    return f"""<!DOCTYPE html>
<html lang="ru">
<head>
<meta charset="utf-8">
<style>
  @page {{
    size: A4;
    margin: 16mm 14mm 18mm 14mm;
    @bottom-center {{
      content: "Inspectra · {title_no} · " counter(page) " / " counter(pages);
      font-family: 'DejaVu Sans', sans-serif;
      font-size: 7.5pt;
      color: #64748b;
    }}
  }}
  * {{ box-sizing: border-box; }}
  body {{
    font-family: 'DejaVu Sans', sans-serif;
    font-size: 9.5pt;
    line-height: 1.35;
    color: #1e293b;
  }}
  .header-table {{ width: 100%; border-collapse: collapse; margin-bottom: 8px; }}
  .header-table td {{ border: none; padding: 0; vertical-align: middle; }}
  .logo {{ width: 190px; }}
  .title-cell {{ text-align: center; }}
  h1 {{
    font-size: 15pt;
    margin: 0 0 4px 0;
    color: #1e3a5f;
    letter-spacing: 0.02em;
  }}
  .subtitle {{ font-size: 9.5pt; color: #475569; }}
  h2 {{
    font-size: 12pt;
    color: #1e3a5f;
    margin: 14px 0 6px 0;
    padding-bottom: 3px;
    border-bottom: 1px solid #cbd5e1;
  }}
  table {{ width: 100%; border-collapse: collapse; }}
  table.grid th, table.grid td {{
    border: 0.5pt solid #cbd5e1;
    padding: 4px 6px;
    vertical-align: top;
    font-size: 8.5pt;
  }}
  table.grid thead th {{
    background: #dbeafe;
    color: #1e3a5f;
    font-weight: bold;
    text-align: left;
  }}
  table.grid tr {{ page-break-inside: avoid; }}
  table.grid thead {{ display: table-header-group; }}
  table.meta th {{
    width: 34%;
    text-align: left;
    background: #f1f5f9;
    border: 0.5pt solid #cbd5e1;
    padding: 4px 6px;
    font-size: 8.5pt;
    font-weight: bold;
  }}
  table.meta td {{
    border: 0.5pt solid #cbd5e1;
    padding: 4px 6px;
    font-size: 8.5pt;
  }}
  table.summary {{
    width: 70%;
  }}
  table.summary th {{
    text-align: left;
    background: #f1f5f9;
    border: 0.5pt solid #cbd5e1;
    padding: 4px 6px;
    font-size: 8.5pt;
    font-weight: bold;
  }}
  table.summary td {{
    border: 0.5pt solid #cbd5e1;
    padding: 4px 6px;
    font-size: 8.5pt;
  }}
  .violations .num {{ width: 22px; text-align: center; }}
  .violation-checklist {{ font-weight: bold; margin-bottom: 2px; }}
  .muted {{ color: #64748b; font-size: 7.5pt; margin-top: 2px; }}
  .flag {{ color: #b91c1c; font-weight: bold; font-size: 7.5pt; margin-top: 2px; }}
  .empty {{ color: #475569; font-style: italic; }}
  .signature-line {{ margin-top: 7px; font-size: 9pt; }}
  .page-break {{ page-break-before: always; }}
  .photo-block {{
    page-break-inside: avoid;
    margin-top: 12px;
  }}
  .photo-caption {{ font-weight: bold; font-size: 8.5pt; margin-bottom: 2px; }}
  .photo-comment {{ font-size: 8pt; color: #475569; margin-bottom: 4px; }}
  .photo {{
    display: block;
    max-width: 100%;
    max-height: 190mm;
    margin: 0 auto;
  }}
</style>
</head>
<body>
  <table class="header-table">
    <tr>
      <td style="width: 38%;">{logo_html}</td>
      <td class="title-cell">
        <h1>ОТЧЁТ О ПРОВЕДЁННОЙ ИНСПЕКЦИИ</h1>
        <div class="subtitle">№ {title_no} от {generated}</div>
      </td>
    </tr>
  </table>

  <h2>Общие сведения</h2>
  <table class="meta"><tbody>{meta_html}</tbody></table>

  <h2>Итоговые показатели</h2>
  <table class="summary"><tbody>{summary_html}</tbody></table>

  {work_permits_html}

  <h2>Реестр выявленных нарушений</h2>
  {violations_html}

  <h2>Подписи</h2>
  {signatures_html}

  {photos_html}
</body>
</html>"""


def render_report_pdf(data: dict) -> bytes:
    """Собрать PDF-отчёт через WeasyPrint и вернуть байты файла."""
    from weasyprint import HTML

    html_content = _build_report_html(data)
    return HTML(string=html_content, base_url=str(ASSETS_DIR)).write_pdf()
