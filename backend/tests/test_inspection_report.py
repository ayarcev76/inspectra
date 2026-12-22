"""Отчёт о проведённой инспекции (PDF/DOCX): рендер, доступ и статусы."""
import io
from datetime import date, datetime
from types import SimpleNamespace

import pytest
from docx import Document
from PIL import Image

from src.core.security import create_access_token, hash_password, password_fingerprint
from src.models.checklist import (
    Checklist,
    ChecklistItem,
    ChecklistItemFlags,
    ChecklistNormativeRef,
    ChecklistSection,
)
from src.models.checklist_type import ChecklistType
from src.models.inspection import (
    Enterprise,
    Inspection,
    InspectionChecklist,
    InspectionItemAnswer,
    InspectionPhoto,
    InspectionWorkPermit,
)
from src.models.organization import Organization
from src.models.user import User, UserRoleEntry
from src.services import inspection_report_service as report_service


def _auth(user: User) -> dict:
    token = create_access_token({
        "sub": str(user.id),
        "roles": [],
        "pv": password_fingerprint(user.password_hash),
    })
    return {"Authorization": f"Bearer {token}"}


def _sample_report_data() -> dict:
    return {
        "inspection_id": "00000000-0000-0000-0000-000000000001",
        "inspection_no": "INS-RPT-0001",
        "status": "completed",
        "status_label": "Завершена",
        "organization_name": "ООО Ромашка",
        "enterprise_name": "Завод №1",
        "department_name": "Цех / Участок 2",
        "workplace": "Цех №2, линия 5",
        "contractor_name": "ООО Подрядчик",
        "inspector_name": "Иванов Иван Иванович",
        "secondary_inspector_name": "Петров Пётр Петрович",
        "period_label": "22.12.2026 10:00 — 22.12.2026 11:00",
        "generated_at_label": "22.12.2026 21:30",
        "score": 50,
        "summary": {
            "total_answers": 2,
            "passed_count": 1,
            "violations_count": 1,
            "na_count": 0,
        },
        "work_permits": [
            {
                "type_code": "hot_work",
                "type_label": "Огневые работы",
                "permit_number": "НД-123",
                "permit_issued_at": "22.12.2026",
                "status_label": "Представлен",
            }
        ],
        "violations": [
            {
                "checklist_name": "Рабочее место",
                "section_name": "Раздел 1",
                "item_number": "1.1",
                "question": "Наличие СИЗ на рабочем месте?",
                "status": "fail",
                "status_label": "Не соответствует",
                "comment": "Работник без защитных очков",
                "normative_refs": [
                    {
                        "doc": "Правила по охране труда",
                        "clause": "1.2",
                        "text": "Работники должны быть обеспечены СИЗ",
                    }
                ],
                "is_auto": False,
                "flags": {"gross_violation": True, "stop_work": False},
                "flags_text": "Грубое нарушение",
                "photos": [],
            }
        ],
        "has_violations": True,
    }


def _make_png_bytes(mode: str = "RGB") -> bytes:
    color = (200, 30, 30) if mode == "RGB" else (200, 30, 30, 128)
    img = Image.new(mode, (64, 48), color)
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    return buf.getvalue()


def _collect_docx_text(data: bytes) -> str:
    document = Document(io.BytesIO(data))
    parts = [p.text for p in document.paragraphs]
    for table in document.tables:
        for row in table.rows:
            for cell in row.cells:
                parts.append(cell.text)
    return "\n".join(parts)


def test_render_docx_contains_report_sections():
    data = _sample_report_data()
    content = report_service.render_report_docx(data)

    assert content[:2] == b"PK"
    text = _collect_docx_text(content)
    assert "ОТЧЁТ О ПРОВЕДЁННОЙ ИНСПЕКЦИИ" in text
    assert "INS-RPT-0001" in text
    assert "Реестр выявленных нарушений" in text
    assert "Наличие СИЗ на рабочем месте?" in text
    assert "Работник без защитных очков" in text
    assert "Правила по охране труда, п. 1.2" in text
    assert "Грубое нарушение" in text
    assert "Огневые работы" in text
    assert "Подписи" in text
    assert "Иванов Иван Иванович" in text


def test_render_docx_with_photo_appendix_and_no_violations():
    data = _sample_report_data()
    data["violations"][0]["photos"] = [
        {"id": "p1", "file_url": "photos/p1.jpg", "image": _make_png_bytes()}
    ]
    content = report_service.render_report_docx(data)
    text = _collect_docx_text(content)
    assert "ФОТООТЧЁТ" in text
    assert "Фото 1." in text

    empty = _sample_report_data()
    empty["violations"] = []
    empty["summary"]["violations_count"] = 0
    content = report_service.render_report_docx(empty)
    text = _collect_docx_text(content)
    assert "Нарушений не выявлено." in text


def test_render_pdf_returns_pdf_bytes():
    data = _sample_report_data()
    content = report_service.render_report_pdf(data)
    assert content.startswith(b"%PDF-")
    assert len(content) > 1000


def test_render_pdf_with_photo_appendix():
    data = _sample_report_data()
    data["violations"][0]["photos"] = [
        {"id": "p1", "file_url": "photos/p1.jpg", "image": _make_png_bytes("RGBA")}
    ]
    content = report_service.render_report_pdf(data)
    assert content.startswith(b"%PDF-")


def test_normalize_image_bytes_converts_to_jpeg_and_resizes():
    raw = _make_png_bytes("RGBA")
    normalized = report_service.normalize_image_bytes(raw, max_side=32)
    assert normalized.startswith(b"\xff\xd8\xff")
    with Image.open(io.BytesIO(normalized)) as img:
        assert img.format == "JPEG"
        assert max(img.size) <= 32


async def test_prepare_report_photos_downloads_and_converts(monkeypatch):
    from src.services.media_service import MediaService

    png = _make_png_bytes("RGBA")
    monkeypatch.setattr(
        MediaService,
        "download_photo",
        lambda self, file_url: (png, "image/png"),
    )
    data = _sample_report_data()
    data["violations"][0]["photos"] = [
        {"id": "p1", "file_url": "photos/p1.png", "image": None}
    ]
    await report_service.prepare_report_photos(data)
    image = data["violations"][0]["photos"][0]["image"]
    assert image is not None
    assert image.startswith(b"\xff\xd8\xff")


async def test_prepare_report_photos_skips_unavailable(monkeypatch):
    from src.services.media_service import MediaService

    def _raise(self, file_url):
        raise RuntimeError("storage unavailable")

    monkeypatch.setattr(MediaService, "download_photo", _raise)
    data = _sample_report_data()
    data["violations"][0]["photos"] = [
        {"id": "p1", "file_url": "photos/missing.png", "image": None}
    ]
    await report_service.prepare_report_photos(data)
    assert data["violations"][0]["photos"][0]["image"] is None


@pytest.fixture
async def report_world(test_session):
    admin = User(
        email="rpt_admin@test.com",
        password_hash=hash_password("secret123"),
        full_name="Админ Отчётов",
        is_active=True,
    )
    inspector_a = User(
        email="rpt_inspector_a@test.com",
        password_hash=hash_password("secret123"),
        full_name="Иванов Иван Иванович",
        is_active=True,
    )
    inspector_b = User(
        email="rpt_inspector_b@test.com",
        password_hash=hash_password("secret123"),
        full_name="Петров Пётр Петрович",
        is_active=True,
    )
    test_session.add_all([admin, inspector_a, inspector_b])
    await test_session.flush()
    test_session.add_all([
        UserRoleEntry(user_id=admin.id, role="admin", scope_level="admin"),
        UserRoleEntry(
            user_id=inspector_a.id,
            role="inspector",
            enterprise_id=None,
            scope_level="department",
        ),
        UserRoleEntry(
            user_id=inspector_b.id,
            role="inspector",
            enterprise_id=None,
            scope_level="department",
        ),
    ])

    org = Organization(name="ООО Ромашка")
    test_session.add(org)
    await test_session.flush()
    enterprise = Enterprise(name="Завод №1", organization_id=org.id)
    test_session.add(enterprise)
    test_session.add(ChecklistType(code="workspace", name="Рабочее место"))
    await test_session.flush()

    template = Checklist(
        name="Шаблон рабочего места",
        type_code="workspace",
        version=1,
        is_active=True,
    )
    test_session.add(template)
    await test_session.flush()
    section = ChecklistSection(
        checklist_id=template.id,
        name="Раздел 1",
        order_index=0,
    )
    test_session.add(section)
    await test_session.flush()
    item_fail = ChecklistItem(
        section_id=section.id,
        question="Наличие СИЗ на рабочем месте?",
        order_index=0,
        category="СИЗ",
    )
    item_pass = ChecklistItem(
        section_id=section.id,
        question="Инструктаж проведён?",
        order_index=1,
    )
    test_session.add_all([item_fail, item_pass])
    await test_session.flush()
    test_session.add(
        ChecklistNormativeRef(
            item_id=item_fail.id,
            normative_doc="Правила по охране труда",
            normative_clause="1.2",
            normative_text="Работники должны быть обеспечены СИЗ",
        )
    )
    test_session.add(
        ChecklistItemFlags(
            item_id=item_fail.id,
            gross_violation=True,
            stop_work=False,
        )
    )

    def _make_inspection(owner, no, status, *, cid=None):
        return Inspection(
            enterprise_id=enterprise.id,
            organization_id=org.id,
            primary_inspector_id=owner.id,
            inspection_no=no,
            checklist_types=["workspace"],
            status=status,
            source="web",
            workplace="Цех №2",
            started_at=datetime(2026, 12, 22, 7, 0, 0),
            completed_at=(
                datetime(2026, 12, 22, 8, 0, 0)
                if status in ("completed", "archived")
                else None
            ),
            score=50,
            violations_count=1,
        )

    ins_completed = _make_inspection(inspector_a, "INS-RPT-0001", "completed")
    ins_draft = _make_inspection(inspector_a, "INS-RPT-0002", "draft")
    ins_foreign = _make_inspection(inspector_b, "INS-RPT-0003", "completed")
    test_session.add_all([ins_completed, ins_draft, ins_foreign])
    await test_session.flush()

    def _add_checklist(inspection):
        ic = InspectionChecklist(
            inspection_id=inspection.id,
            checklist_id=template.id,
            checklist_type_code="workspace",
            status=inspection.status,
        )
        return ic

    ic_completed = _add_checklist(ins_completed)
    ic_foreign = _add_checklist(ins_foreign)
    test_session.add_all([ic_completed, ic_foreign])
    await test_session.flush()

    test_session.add_all([
        InspectionItemAnswer(
            inspection_checklist_id=ic_completed.id,
            checklist_item_id=item_fail.id,
            status="fail",
            comment="Работник без защитных очков",
            answered_at=datetime(2026, 12, 22, 7, 30, 0),
        ),
        InspectionItemAnswer(
            inspection_checklist_id=ic_completed.id,
            checklist_item_id=item_pass.id,
            status="pass",
            answered_at=datetime(2026, 12, 22, 7, 31, 0),
        ),
        InspectionItemAnswer(
            inspection_checklist_id=ic_foreign.id,
            checklist_item_id=item_fail.id,
            status="pass",
        ),
        InspectionWorkPermit(
            inspection_id=ins_completed.id,
            checklist_type_code="hot_work",
            permit_number="НД-123",
            permit_issued_at=date(2026, 12, 22),
            is_absent=False,
        ),
    ])
    await test_session.commit()

    return SimpleNamespace(
        admin=admin,
        inspector_a=inspector_a,
        inspector_b=inspector_b,
        enterprise=enterprise,
        template=template,
        ins_completed=ins_completed,
        ins_draft=ins_draft,
        ins_foreign=ins_foreign,
    )


def test_report_pdf_endpoint_returns_file(client, report_world):
    response = client.get(
        f"/api/v1/inspections/{report_world.ins_completed.id}/report?format=pdf",
        headers=_auth(report_world.inspector_a),
    )
    assert response.status_code == 200, response.text
    assert response.headers["content-type"].startswith("application/pdf")
    assert "attachment" in response.headers["content-disposition"]
    assert "INS-RPT-0001" in response.headers["content-disposition"]
    assert response.content.startswith(b"%PDF-")


def test_report_docx_endpoint_contains_violations(client, report_world):
    response = client.get(
        f"/api/v1/inspections/{report_world.ins_completed.id}/report?format=docx",
        headers=_auth(report_world.admin),
    )
    assert response.status_code == 200, response.text
    assert (
        response.headers["content-type"]
        == "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
    )
    assert response.headers["content-disposition"].endswith(
        'inspection-report-INS-RPT-0001.docx"'
    )
    text = _collect_docx_text(response.content)
    assert "ОТЧЁТ О ПРОВЕДЁННОЙ ИНСПЕКЦИИ" in text
    assert "INS-RPT-0001" in text
    assert "Наличие СИЗ на рабочем месте?" in text
    assert "Работник без защитных очков" in text
    assert "Правила по охране труда, п. 1.2" in text
    assert "Грубое нарушение" in text
    assert "НД-123" in text
    assert "Всего пунктов" in text


def test_report_draft_inspection_returns_409(client, report_world):
    response = client.get(
        f"/api/v1/inspections/{report_world.ins_draft.id}/report?format=pdf",
        headers=_auth(report_world.inspector_a),
    )
    assert response.status_code == 409
    body = response.json()
    error = body.get("error") if isinstance(body, dict) else None
    message = (
        error.get("message") if isinstance(error, dict) else None
    ) or body.get("detail", "")
    assert "завершённых" in message


def test_report_foreign_inspection_returns_403(client, report_world):
    response = client.get(
        f"/api/v1/inspections/{report_world.ins_foreign.id}/report?format=pdf",
        headers=_auth(report_world.inspector_a),
    )
    assert response.status_code == 403


def test_report_invalid_format_returns_422(client, report_world):
    response = client.get(
        f"/api/v1/inspections/{report_world.ins_completed.id}/report?format=xls",
        headers=_auth(report_world.inspector_a),
    )
    assert response.status_code == 422


def test_report_not_found_returns_404(client, report_world):
    response = client.get(
        "/api/v1/inspections/11111111-1111-1111-1111-111111111111/report?format=pdf",
        headers=_auth(report_world.admin),
    )
    assert response.status_code == 404
