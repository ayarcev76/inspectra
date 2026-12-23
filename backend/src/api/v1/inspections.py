import asyncio
import uuid

from fastapi import APIRouter, Depends, HTTPException, Query
from fastapi.responses import JSONResponse, Response
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, update
from typing import Dict, List
from uuid import UUID
from datetime import datetime, timezone
from sqlalchemy.orm import selectinload

from ...core.dependencies import get_db
from ...api.deps import (
    get_current_user_full,
    ensure_inspection_access,
    ensure_enterprise_access,
    inspection_scope_condition,
    is_admin,
    is_full_admin,
)
from ...models.inspection import (
    Inspection, InspectionChecklist, InspectionItemAnswer, InspectionPhoto,
    InspectionWorkPermit, Enterprise, SubDepartment,
)
from ...models.organization import ContractorOrganization
from ...models.user import User
from ...models.checklist import (
    Checklist, ChecklistSection, ChecklistItem, ChecklistNormativeRef,
    ChecklistItemFlags, ChecklistItemTimeEstimate, ChecklistItemDependency,
)
from ...core.constants import InspectionStatus, AnswerStatus, NAType, InspectionSource
from ...schemas.inspection import (
    InspectionCreate, InspectionUpdate, InspectionOut, InspectionListResponse,
    InspectionItemAnswerCreate, InspectionItemAnswerBulkCreate,
    InspectionItemAnswerOut, PhotoOut,
    ChecklistQuestionsOut, SectionGroupOut, ChecklistQuestionOut,
    AnswerSaveRequest, AnswerSaveResponse,
)
from ...services.media_service import MediaService
from ...services.tombstone_service import add_tombstone
from ...services import inspection_report_service
from ...services.checklist_dependencies import compute_auto_answers
from ...services.notification_service import dispatch_event
from ...core.scoring import calculate_score, count_outcomes, count_violations

router = APIRouter(prefix="/inspections")


def _photo_to_dict(p):
    """Convert InspectionPhoto ORM object to dict."""
    return {
        "id": str(p.id),
        "answer_id": str(p.answer_id),
        "file_url": p.file_url,
        "file_size": p.file_size,
        "mime_type": p.mime_type,
        "latitude": p.latitude,
        "longitude": p.longitude,
        "checksum": getattr(p, "checksum", None),
        "updated_at": (
            p.updated_at.isoformat()
            if getattr(p, "updated_at", None)
            else None
        ),
    }


def _answer_to_dict(a, include_photos=True):
    """Convert InspectionItemAnswer ORM object to dict."""
    return {
        "id": str(a.id),
        "inspection_checklist_id": str(a.inspection_checklist_id),
        "checklist_item_id": str(a.checklist_item_id),
        "status": a.status,
        "na_subtype": a.na_subtype,
        "comment": a.comment,
        "answered_at": a.answered_at.isoformat() if a.answered_at else None,
        "is_offline": a.is_offline,
        "synced_at": a.synced_at.isoformat() if a.synced_at else None,
        "updated_at": a.updated_at.isoformat() if getattr(a, "updated_at", None) else None,
        "client_answer_id": getattr(a, "client_answer_id", None),
        "is_auto": bool(getattr(a, "is_auto", False)),
        "photos": (
            [_photo_to_dict(p) for p in (getattr(a, "photos", None) or [])]
            if include_photos
            else []
        ),
    }


def _as_aware_utc(value: datetime | None) -> datetime | None:
    """Привести время к timezone-aware UTC для сравнения с БД."""
    if value is None:
        return None
    if value.tzinfo is None:
        return value.replace(tzinfo=timezone.utc)
    return value.astimezone(timezone.utc)


def _to_naive_utc(value: datetime | None) -> datetime | None:
    """Привести время к naive UTC для колонок TIMESTAMP WITHOUT TIME ZONE."""
    if value is None:
        return None
    if value.tzinfo is None:
        return value
    return value.astimezone(timezone.utc).replace(tzinfo=None)


async def _item_section_map(db: AsyncSession, template: Checklist) -> dict:
    """Сопоставить id пунктов шаблона с id их разделов."""
    rows = await db.execute(
        select(ChecklistItem.id, ChecklistItem.section_id)
        .join(ChecklistSection, ChecklistItem.section_id == ChecklistSection.id)
        .where(ChecklistSection.checklist_id == template.id)
    )
    return {row[0]: row[1] for row in rows.all()}


async def _recompute_inspection_totals(db: AsyncSession, inspection_id) -> tuple:
    """Пересчитать score и число нарушений по ВСЕМ чек-листам инспекции.

    Возвращает (total_answered, passed_count, violations_count, score).
    """
    checklists = (
        await db.execute(
            select(InspectionChecklist).where(
                InspectionChecklist.inspection_id == inspection_id
            )
        )
    ).scalars().all()

    answers = []
    item_section: dict = {}
    for ic in checklists:
        ic_answers = (
            await db.execute(
                select(InspectionItemAnswer).where(
                    InspectionItemAnswer.inspection_checklist_id == ic.id
                )
            )
        ).scalars().all()
        answers.extend(ic_answers)
        template = await _resolve_template_for_ic(db, ic)
        if template:
            item_section.update(await _item_section_map(db, template))

    total = len(answers)
    passed, failed = count_outcomes(answers, item_section)
    violations = count_violations(answers)
    score = calculate_score(passed, failed)
    return total, passed, violations, score


async def _resolve_template_for_ic(db: AsyncSession, ic: InspectionChecklist) -> Checklist | None:
    """Шаблон для чек-листа инспекции.

    Сначала берём конкретную зафиксированную версию (ic.checklist_id),
    и только для старых записей без версии — последний шаблон по type_code.
    """
    if ic.checklist_id:
        template = await db.get(Checklist, ic.checklist_id)
        if template:
            return template
    template_stmt = (
        select(Checklist)
        .where(Checklist.type_code == ic.checklist_type_code)
        .order_by(Checklist.version.desc())
        .limit(1)
    )
    return (await db.execute(template_stmt)).scalar_one_or_none()


async def _load_template_dependencies(db: AsyncSession, template_id) -> List[dict]:
    """Загрузить зависимости пунктов шаблона для рантайма."""
    rows = await db.execute(
        select(ChecklistItemDependency).where(
            ChecklistItemDependency.checklist_id == template_id
        )
    )
    return [
        {
            "trigger_item_id": row.trigger_item_id,
            "dependent_item_id": row.dependent_item_id,
            "trigger_status": row.trigger_status,
            "auto_status": row.auto_status,
            "auto_na_subtype": row.auto_na_subtype,
        }
        for row in rows.scalars().all()
    ]


async def _apply_dependency_rules(
    db: AsyncSession,
    inspection: Inspection,
    ic: InspectionChecklist,
    template: Checklist,
) -> Dict[str, InspectionItemAnswer]:
    """Пересчитать и применить автоответы по зависимостям шаблона.

    Возвращает карту `item_id -> answer` для всех актуальных автоответов
    (включая уже существовавшие), чтобы клиент получил их id/версии.
    Неактуальные автоответы удаляются (с tombstone для delta-sync).
    """
    dependencies = await _load_template_dependencies(db, template.id)
    if not dependencies:
        return {}

    await db.flush()
    rows = (await db.execute(
        select(InspectionItemAnswer).where(
            InspectionItemAnswer.inspection_checklist_id == ic.id
        )
    )).scalars().all()
    existing_by_item = {str(a.checklist_item_id): a for a in rows}
    answers_dict = {
        item_id: {
            "status": a.status,
            "na_subtype": a.na_subtype,
            "comment": a.comment,
            "is_auto": bool(a.is_auto),
        }
        for item_id, a in existing_by_item.items()
    }

    target = compute_auto_answers(dependencies, answers_dict)
    now_utc = datetime.now(timezone.utc).replace(tzinfo=None)

    # 1. Удалить автоответы, потерявшие активный триггер.
    for item_id, answer in list(existing_by_item.items()):
        if item_id not in target and answer.is_auto:
            await add_tombstone(
                db,
                "answer",
                str(answer.id),
                inspection=inspection,
                payload={
                    "inspection_id": str(inspection.id),
                    "inspection_checklist_id": str(ic.id),
                    "checklist_item_id": item_id,
                    "client_answer_id": answer.client_answer_id,
                },
            )
            await db.delete(answer)

    # 2. Создать/обновить автоответы; снять is_auto с ручных, если нужно.
    auto_answers: Dict[str, InspectionItemAnswer] = {}
    for item_id, desired in target.items():
        is_auto = bool(desired.get("is_auto"))
        existing = existing_by_item.get(item_id)
        if not is_auto:
            if existing is not None and existing.is_auto:
                existing.is_auto = False
            continue

        desired_status = desired["status"]
        desired_na = desired["na_subtype"] if desired_status == "na" else None
        if existing is None:
            new_answer = InspectionItemAnswer(
                inspection_checklist_id=ic.id,
                checklist_item_id=UUID(item_id),
                status=desired_status,
                na_subtype=desired_na,
                comment=None,
                answered_at=now_utc,
                is_offline=False,
                synced_at=now_utc,
                is_auto=True,
            )
            db.add(new_answer)
            auto_answers[item_id] = new_answer
        else:
            if (
                existing.status != desired_status
                or existing.na_subtype != desired_na
                or existing.comment is not None
                or not existing.is_auto
            ):
                existing.status = desired_status
                existing.na_subtype = desired_na
                existing.comment = None
                existing.is_auto = True
                existing.answered_at = existing.answered_at or now_utc
                existing.synced_at = now_utc
            auto_answers[item_id] = existing

    await db.flush()
    return auto_answers


async def _resolve_place(db: AsyncSession, inspection: Inspection) -> tuple:
    """Название предприятия и путь подразделений (от корня к выбранному).

    Возвращает (enterprise_name, department_path) — список имён от верхнего
    подразделения до того, что указан в инспекции.
    """
    enterprise_name = None
    if inspection.enterprise_id:
        enterprise = await db.get(Enterprise, inspection.enterprise_id)
        enterprise_name = enterprise.name if enterprise else None

    path: list[str] = []
    dept_id = inspection.department_id
    seen: set = set()
    while dept_id and dept_id not in seen:
        seen.add(dept_id)
        dept = await db.get(SubDepartment, dept_id)
        if not dept:
            break
        path.append(dept.name)
        dept_id = dept.parent_id
    path.reverse()
    return enterprise_name, path


async def _validate_inspection_completion(db: AsyncSession, inspection: Inspection) -> None:
    """Правила завершения: все пункты отвечены, у нарушений есть комментарий,
    обязательные фото приложены."""
    ics_stmt = (
        select(InspectionChecklist)
        .where(InspectionChecklist.inspection_id == inspection.id)
        .options(
            selectinload(InspectionChecklist.answers)
            .selectinload(InspectionItemAnswer.photos)
        )
    )
    ics = (await db.execute(ics_stmt)).scalars().all()
    if not ics:
        raise HTTPException(status_code=409, detail="В инспекции нет чек-листов")

    max_details = 5

    def _with_details(prefix: str, details: list[str]) -> str:
        if not details:
            return prefix
        lines = details[:max_details]
        if len(details) > max_details:
            lines.append(f"… и ещё {len(details) - max_details}")
        return prefix + "\n" + "\n".join(f"• {line}" for line in lines)

    missing = 0
    empty_comments = 0
    missing_details: list[str] = []
    comment_details: list[str] = []
    item_meta: dict = {}
    for ic in ics:
        template = await _resolve_template_for_ic(db, ic)
        if template is None:
            raise HTTPException(status_code=409, detail="Не найден шаблон чек-листа инспекции")
        checklist_name = template.name or ic.checklist_type_code
        item_rows = await db.execute(
            select(ChecklistItem.id, ChecklistItem.question)
            .where(
                ChecklistItem.section_id.in_(
                    select(ChecklistSection.id).where(ChecklistSection.checklist_id == template.id)
                )
            )
            .order_by(ChecklistItem.order_index)
        )
        items = [(row[0], row[1]) for row in item_rows.all()]
        for item_id, question in items:
            item_meta[item_id] = (checklist_name, question or "")
        answered = {a.checklist_item_id for a in ic.answers}
        for item_id, question in items:
            if item_id not in answered:
                missing += 1
                missing_details.append(
                    f"Чек-лист «{checklist_name}»: не заполнен пункт "
                    f"«{question or item_id}»"
                )
        for a in ic.answers:
            if (
                a.status == AnswerStatus.FAIL.value
                and not a.is_auto
                and not (a.comment or "").strip()
            ):
                empty_comments += 1
                _, question = item_meta.get(
                    a.checklist_item_id,
                    (checklist_name, str(a.checklist_item_id)),
                )
                comment_details.append(
                    f"Чек-лист «{checklist_name}»: у пункта «{question}» "
                    "отсутствует комментарий к нарушению"
                )

    if missing:
        raise HTTPException(
            status_code=409,
            detail=_with_details(
                f"Не все пункты заполнены: осталось {missing}",
                missing_details,
            ),
        )
    if empty_comments:
        raise HTTPException(
            status_code=409,
            detail=_with_details(
                f"У {empty_comments} нарушений отсутствует комментарий",
                comment_details,
            ),
        )

    all_answers = [a for ic in ics for a in ic.answers]
    flags_by_item = {}
    if all_answers:
        flags_rows = await db.execute(
            select(ChecklistItem)
            .options(selectinload(ChecklistItem.flags))
            .where(ChecklistItem.id.in_([a.checklist_item_id for a in all_answers]))
        )
        flags_by_item = {i.id: i.flags for i in flags_rows.scalars().all() if i.flags}

    photo_missing = 0
    photo_details: list[str] = []
    for answer in all_answers:
        if answer.is_auto:
            continue
        flags = flags_by_item.get(answer.checklist_item_id)
        if not flags or answer.photos:
            continue
        if answer.status == AnswerStatus.PASS.value and flags.photo_required_yes:
            photo_missing += 1
        elif answer.status == AnswerStatus.FAIL.value and flags.photo_required_no:
            photo_missing += 1
        else:
            continue
        checklist_name, question = item_meta.get(
            answer.checklist_item_id,
            ("", str(answer.checklist_item_id)),
        )
        photo_details.append(
            f"Чек-лист «{checklist_name}»: к пункту «{question}» "
            "не приложено обязательное фото"
        )

    if photo_missing:
        raise HTTPException(
            status_code=409,
            detail=_with_details(
                f"Не приложены обязательные фото по {photo_missing} пунктам",
                photo_details,
            ),
        )


def _ic_to_dict(ic):
    """Convert InspectionChecklist ORM object to dict."""
    return {
        "id": str(ic.id),
        "inspection_id": str(ic.inspection_id),
        "checklist_id": str(ic.checklist_id) if ic.checklist_id else None,
        "checklist_type_code": ic.checklist_type_code,
        "checklist_name": getattr(ic, "checklist_name", None),
        "status": ic.status,
        "started_at": ic.started_at.isoformat() if ic.started_at else None,
        "completed_at": ic.completed_at.isoformat() if ic.completed_at else None,
        "client_uuid": getattr(ic, "client_uuid", None),
        "updated_at": (
            getattr(ic, "updated_at", None).isoformat()
            if getattr(ic, "updated_at", None)
            else None
        ),
        "answers": [_answer_to_dict(a) for a in ic.answers or []],
    }


def _inspection_to_dict(inspection):
    """Convert Inspection ORM object to dict."""
    return {
        "id": str(inspection.id),
        "enterprise_id": str(inspection.enterprise_id),
        "department_id": str(inspection.department_id) if inspection.department_id else None,
        "primary_inspector_id": str(inspection.primary_inspector_id),
        "inspection_no": inspection.inspection_no,
        "workplace": inspection.workplace,
        "checklist_types": list(inspection.checklist_types) if inspection.checklist_types else [],
        "status": inspection.status,
        "started_at": inspection.started_at.isoformat() if inspection.started_at else None,
        "completed_at": inspection.completed_at.isoformat() if inspection.completed_at else None,
        "submitted_at": inspection.submitted_at.isoformat() if inspection.submitted_at else None,
        "created_at": inspection.created_at.isoformat() if inspection.created_at else None,
        "updated_at": (
            inspection.updated_at.isoformat()
            if getattr(inspection, "updated_at", None)
            else None
        ),
        "client_uuid": getattr(inspection, "client_uuid", None),
        "score": inspection.score,
        "violations_count": inspection.violations_count,
        "source": inspection.source,
        "contractor_organization_id": (
            str(inspection.contractor_organization_id)
            if getattr(inspection, "contractor_organization_id", None)
            else None
        ),
        "work_permits": [
            {
                "id": str(wp.id),
                "checklist_type_code": wp.checklist_type_code,
                "permit_number": wp.permit_number,
                "permit_issued_at": (
                    wp.permit_issued_at.isoformat()
                    if wp.permit_issued_at
                    else None
                ),
                "is_absent": bool(wp.is_absent),
            }
            for wp in (getattr(inspection, "work_permits", None) or [])
        ],
        "checklists": [_ic_to_dict(c) for c in inspection.checklists],
    }


@router.get("/")
async def list_inspections(
    skip: int = 0,
    limit: int = 100,
    status: str = None,
    enterprise_id: str = None,
    inspector_id: str = None,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Список инспекций с фильтрацией."""
    scope_condition = await inspection_scope_condition(db, user)
    stmt = (
        select(Inspection)
        .options(
            selectinload(Inspection.checklists)
            .selectinload(InspectionChecklist.answers)
            .selectinload(InspectionItemAnswer.photos),
        )
    )
    count_stmt = select(func.count()).select_from(Inspection)

    if scope_condition is not None:
        stmt = stmt.where(scope_condition)
        count_stmt = count_stmt.where(scope_condition)

    if status:
        stmt = stmt.where(Inspection.status == status)
        count_stmt = count_stmt.where(Inspection.status == status)
    if enterprise_id:
        stmt = stmt.where(Inspection.enterprise_id == UUID(enterprise_id))
        count_stmt = count_stmt.where(Inspection.enterprise_id == UUID(enterprise_id))
    if inspector_id:
        stmt = stmt.where(Inspection.primary_inspector_id == UUID(inspector_id))
        count_stmt = count_stmt.where(Inspection.primary_inspector_id == UUID(inspector_id))

    count_result = await db.execute(count_stmt)
    total = count_result.scalar_one()

    stmt = stmt.offset(skip).limit(limit).order_by(Inspection.created_at.desc())
    result = await db.execute(stmt)
    inspections = result.scalars().all()

    # Имена предприятий и путь подразделений — одним батчем запросов.
    enterprise_names: dict = {}
    dept_names: dict = {}
    if any(i.enterprise_id for i in inspections):
        ent_ids = list({i.enterprise_id for i in inspections if i.enterprise_id})
        ent_result = await db.execute(
            select(Enterprise.name, Enterprise.id).where(Enterprise.id.in_(ent_ids))
        )
        enterprise_names = {eid: name for name, eid in ent_result.all()}
    if any(i.department_id for i in inspections):
        dept_ids = list({i.department_id for i in inspections if i.department_id})
        dept_result = await db.execute(
            select(SubDepartment.id, SubDepartment.name, SubDepartment.parent_id).where(
                SubDepartment.id.in_(dept_ids)
            )
        )
        dept_names = {did: (name, parent_id) for did, name, parent_id in dept_result.all()}

    def _department_path(department_id):
        path = []
        seen = set()
        did = department_id
        while did and did not in seen:
            seen.add(did)
            entry = dept_names.get(did)
            if not entry:
                break
            name, parent_id = entry
            path.append(name)
            did = parent_id
        path.reverse()
        return path

    contractor_names: dict = {}
    contractor_ids = list({
        i.contractor_organization_id
        for i in inspections
        if getattr(i, "contractor_organization_id", None)
    })
    if contractor_ids:
        cont_result = await db.execute(
            select(ContractorOrganization.id, ContractorOrganization.name).where(
                ContractorOrganization.id.in_(contractor_ids)
            )
        )
        contractor_names = {cid: name for cid, name in cont_result.all()}

    inspector_names: dict = {}
    inspector_ids = list({
        i.primary_inspector_id for i in inspections if i.primary_inspector_id
    })
    if inspector_ids:
        user_result = await db.execute(
            select(User.id, User.full_name).where(User.id.in_(inspector_ids))
        )
        inspector_names = {uid: name for uid, name in user_result.all()}

    items = []
    for i in inspections:
        item = _inspection_to_dict(i)
        item["enterprise_name"] = enterprise_names.get(i.enterprise_id) if i.enterprise_id else None
        item["primary_inspector_name"] = inspector_names.get(i.primary_inspector_id)
        contractor_id = getattr(i, "contractor_organization_id", None)
        item["contractor_organization_name"] = contractor_names.get(contractor_id) if contractor_id else None
        department_path = _department_path(i.department_id) if i.department_id else []
        item["department_name"] = department_path[-1] if department_path else None
        item["department_path"] = department_path or None
        items.append(item)

    return JSONResponse(content={"total": total, "skip": skip, "limit": limit, "items": items})


@router.get("/{inspection_id}")
async def get_inspection(
    inspection_id: UUID,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Получить инспекцию по ID."""
    stmt = (
        select(Inspection)
        .options(
            selectinload(Inspection.checklists)
            .selectinload(InspectionChecklist.answers)
            .selectinload(InspectionItemAnswer.photos),
        )
        .where(Inspection.id == inspection_id)
    )
    result = await db.execute(stmt)
    inspection = result.scalar_one_or_none()
    if not inspection:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")

    await ensure_inspection_access(db, user, inspection)
    enterprise_name, department_path = await _resolve_place(db, inspection)
    contractor_name = None
    if getattr(inspection, "contractor_organization_id", None):
        contractor = await db.get(ContractorOrganization, inspection.contractor_organization_id)
        contractor_name = contractor.name if contractor else None
    inspector = await db.get(User, inspection.primary_inspector_id)
    inspector_name = inspector.full_name if inspector else None

    # Load template data for each checklist and enrich answers
    enriched_checklists = []
    for ic in inspection.checklists:
        # Find active template for this checklist type
        template = await _resolve_template_for_ic(db, ic)
        ic.checklist_name = template.name if template else None

        # Enrich answers with question text and normative_refs from template
        total_items = None
        if template:
            # Load template sections with items
            sections_stmt = (
                select(ChecklistSection)
                .where(ChecklistSection.checklist_id == template.id)
                .options(selectinload(ChecklistSection.items))
                .order_by(ChecklistSection.order_index)
            )
            sections = (await db.execute(sections_stmt)).scalars().all()

            # Load normative_refs for all items
            item_ids = [item.id for section in sections for item in section.items]
            total_items = len(item_ids)
            nr_by_item: dict = {}
            if item_ids:
                nr_result = await db.execute(
                    select(ChecklistNormativeRef).where(ChecklistNormativeRef.item_id.in_(item_ids))
                )
                for nr in nr_result.scalars().all():
                    nr_by_item.setdefault(nr.item_id, []).append({
                        "normative_doc": nr.normative_doc,
                        "normative_clause": nr.normative_clause,
                        "normative_text": nr.normative_text,
                    })

            # Load flags for all items
            fl_by_item: dict = {}
            if item_ids:
                fl_result = await db.execute(
                    select(ChecklistItemFlags).where(ChecklistItemFlags.item_id.in_(item_ids))
                )
                for r in fl_result.scalars().all():
                    fl_by_item[r.item_id] = {
                        "stop_work": r.stop_work,
                        "gross_violation": r.gross_violation,
                        "safety_rule_id": str(r.safety_rule_id) if r.safety_rule_id else None,
                        "photo_required_yes": r.photo_required_yes,
                        "photo_required_no": r.photo_required_no,
                        "allow_na": r.allow_na,
                    }

            # Build item lookup + нумерация пунктов вида "<раздел>.<пункт>" (1.1)
            item_by_id: dict = {}
            number_by_item: dict = {}
            for sec_idx, section in enumerate(sections, start=1):
                for item_idx, item in enumerate(
                    sorted(section.items, key=lambda x: x.order_index), start=1
                ):
                    item_by_id[item.id] = item
                    number_by_item[item.id] = f"{sec_idx}.{item_idx}"

            # Enrich answers
            enriched_answers = []
            for answer in (ic.answers or []):
                enriched = _answer_to_dict(answer)
                item = item_by_id.get(answer.checklist_item_id)
                if item:
                    enriched["question"] = item.question
                    enriched["item_number"] = number_by_item.get(answer.checklist_item_id)
                    enriched["normative_refs"] = nr_by_item.get(answer.checklist_item_id, [])
                    enriched["flags"] = fl_by_item.get(answer.checklist_item_id)
                enriched_answers.append(enriched)
        else:
            # Нет шаблона — отдаём ответы без обогащения
            enriched_answers = [_answer_to_dict(a) for a in (ic.answers or [])]

        # Не присваиваем список словарей в ORM-связь ic.answers —
        # это ломает SQLAlchemy ('dict' object has no attribute '_sa_instance_state').
        checklist_dict = _ic_to_dict(ic)
        checklist_dict["answers"] = enriched_answers
        checklist_dict["answered_count"] = len(ic.answers or [])
        checklist_dict["total_items"] = total_items
        enriched_checklists.append(checklist_dict)

    return JSONResponse(content={
        "id": str(inspection.id),
        "enterprise_id": str(inspection.enterprise_id),
        "enterprise_name": enterprise_name,
        "department_id": str(inspection.department_id) if inspection.department_id else None,
        "department_name": department_path[-1] if department_path else None,
        "department_path": department_path,
        "primary_inspector_id": str(inspection.primary_inspector_id),
        "primary_inspector_name": inspector_name,
        "inspection_no": inspection.inspection_no,
        "workplace": inspection.workplace,
        "checklist_types": list(inspection.checklist_types) if inspection.checklist_types else [],
        "status": inspection.status,
        "started_at": inspection.started_at.isoformat() if inspection.started_at else None,
        "completed_at": inspection.completed_at.isoformat() if inspection.completed_at else None,
        "submitted_at": inspection.submitted_at.isoformat() if inspection.submitted_at else None,
        "created_at": inspection.created_at.isoformat() if inspection.created_at else None,
        "updated_at": inspection.updated_at.isoformat() if inspection.updated_at else None,
        "client_uuid": getattr(inspection, "client_uuid", None),
        "score": inspection.score,
        "violations_count": inspection.violations_count,
        "source": inspection.source,
        "contractor_organization_id": (
            str(inspection.contractor_organization_id)
            if getattr(inspection, "contractor_organization_id", None)
            else None
        ),
        "contractor_organization_name": contractor_name,
        "work_permits": [
            {
                "id": str(wp.id),
                "checklist_type_code": wp.checklist_type_code,
                "permit_number": wp.permit_number,
                "permit_issued_at": (
                    wp.permit_issued_at.isoformat()
                    if wp.permit_issued_at
                    else None
                ),
                "is_absent": bool(wp.is_absent),
            }
            for wp in (getattr(inspection, "work_permits", None) or [])
        ],
        "checklists": enriched_checklists,
    })


@router.get("/{inspection_id}/report")
async def download_inspection_report(
    inspection_id: UUID,
    format: str = Query("pdf", pattern="^(pdf|docx)$"),
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Скачать отчёт о проведённой инспекции в PDF или DOCX.

    Отчёт доступен только для инспекций в статусах «Завершена» и «Архив».
    """
    inspection = await db.get(Inspection, inspection_id)
    if not inspection:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")

    await ensure_inspection_access(db, user, inspection)

    status_value = (
        inspection.status.value
        if hasattr(inspection.status, "value")
        else inspection.status
    )
    if status_value not in inspection_report_service.REPORT_ALLOWED_STATUSES:
        raise HTTPException(
            status_code=409,
            detail="Отчёт доступен только для завершённых инспекций",
        )

    data = await inspection_report_service.build_inspection_report_data(
        db, inspection_id
    )
    await inspection_report_service.prepare_report_photos(data)

    if format == "docx":
        content = await asyncio.to_thread(
            inspection_report_service.render_report_docx, data
        )
        media_type = (
            "application/vnd.openxmlformats-officedocument"
            ".wordprocessingml.document"
        )
        extension = "docx"
    else:
        content = await asyncio.to_thread(
            inspection_report_service.render_report_pdf, data
        )
        media_type = "application/pdf"
        extension = "pdf"

    safe_no = "".join(
        ch for ch in (inspection.inspection_no or str(inspection.id))
        if ch.isalnum() or ch in "-_"
    ) or str(inspection.id)
    filename = f"inspection-report-{safe_no}.{extension}"

    return Response(
        content=content,
        media_type=media_type,
        headers={
            "Content-Disposition": f'attachment; filename="{filename}"',
            "Cache-Control": "no-store",
        },
    )


@router.post("/", status_code=201)
async def create_inspection(
    body: InspectionCreate,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Создать инспекцию.

    Поддерживает идемпотентное офлайн-создание по `client_uuid`: повторный
    запрос с тем же ключом возвращает уже созданную инспекцию (200), не
    создавая дубликат и новый номер.
    """
    enterprise_id = UUID(body.enterprise_id)
    # Создавать инспекции могут инспектор и администратор в пределах своего scope.
    # Руководитель и подрядчик работают в режиме просмотра.
    # ensure_enterprise_access(..., write=True) предназначен для редактирования
    # самого предприятия и запрещён инспектору, поэтому здесь проверяем доступ
    # к предприятию на чтение (scope) и роль создателя.
    if not is_admin(user):
        roles = {r.role for r in (user.user_roles or [])}
        if "inspector" not in roles:
            raise HTTPException(
                status_code=403,
                detail="Создание инспекции доступно инспектору",
            )
    await ensure_enterprise_access(db, user, enterprise_id, write=False)

    contractor_id = None
    if body.contractor_organization_id:
        try:
            contractor_id = UUID(body.contractor_organization_id)
        except (ValueError, TypeError):
            raise HTTPException(status_code=422, detail="Некорректный идентификатор подрядной организации")
        contractor = await db.get(ContractorOrganization, contractor_id)
        if contractor is None:
            raise HTTPException(status_code=404, detail="Подрядная организация не найдена")

    # Проверяем повторную отправку по клиентскому идентификатору.
    if body.client_uuid:
        replay_uuid = None
        try:
            replay_uuid = UUID(body.client_uuid)
        except (ValueError, TypeError):
            replay_uuid = None
        replay_condition = Inspection.client_uuid == body.client_uuid
        if replay_uuid is not None:
            replay_condition = replay_condition | (Inspection.id == replay_uuid)
        replay_stmt = (
            select(Inspection)
            .options(
                selectinload(Inspection.checklists)
                .selectinload(InspectionChecklist.answers)
                .selectinload(InspectionItemAnswer.photos),
            )
            .where(replay_condition)
        )
        existing = (await db.execute(replay_stmt)).unique().scalar_one_or_none()
        if existing is not None:
            await ensure_inspection_access(db, user, existing, write=True)
            return JSONResponse(content=_inspection_to_dict(existing), status_code=200)

    # Генерируем номер ДО добавления в сессию (autoflush бросает IntegrityError)
    # Ищем максимальный номер в текущем году, а не последнюю запись
    year = datetime.now(timezone.utc).year
    prefix = f"INS-{year}-"

    # Сериализуем выдачу номеров в рамках года: advisory-лок снимается при
    # завершении транзакции, поэтому параллельные создания не получат один номер.
    await db.execute(select(func.pg_advisory_xact_lock(1, year)))

    last = await db.execute(
        select(Inspection.inspection_no)
        .where(Inspection.inspection_no.like(f"{prefix}%"))
        .order_by(Inspection.inspection_no.desc())
        .limit(1)
    )
    last_no = last.scalar_one_or_none()
    
    if last_no:
        num = int(last_no.split('-')[2]) + 1
    else:
        num = 1
    
    next_inspection_no = f"INS-{year}-{num:04d}"

    # Автодобавление чек-листа "Рабочее место"
    checklist_types = list(body.checklist_types)
    if "workspace" not in checklist_types:
        checklist_types.append("workspace")

    # Офлайн-клиент может передать собственный UUID инспекции — используем его
    # как первичный ключ, чтобы локальные ссылки не требовали переназначения.
    inspection_id = None
    if body.client_uuid:
        try:
            inspection_id = UUID(body.client_uuid)
        except (ValueError, TypeError):
            inspection_id = None

    inspection = Inspection(
        id=inspection_id if inspection_id is not None else uuid.uuid4(),
        enterprise_id=enterprise_id,
        department_id=UUID(body.department_id) if body.department_id else None,
        contractor_organization_id=contractor_id,
        primary_inspector_id=user.id,
        inspection_no=next_inspection_no,
        checklist_types=checklist_types,
        workplace=body.workplace,
        status=InspectionStatus.DRAFT,
        source=body.source or InspectionSource.WEB,
        client_uuid=body.client_uuid,
    )
    db.add(inspection)

    await db.flush()

    # Наряды-допуски по видам работ повышенной опасности.
    seen_permit_types: set[str] = set()
    for wp in (body.work_permits or []):
        code = (wp.checklist_type_code or "").strip()
        if not code or code in seen_permit_types:
            continue
        seen_permit_types.add(code)
        is_absent = bool(wp.is_absent)
        permit_number = (
            "Не представлен"
            if is_absent
            else ((wp.permit_number or "").strip() or None)
        )
        permit_issued_at = None if is_absent else wp.permit_issued_at
        db.add(
            InspectionWorkPermit(
                inspection_id=inspection.id,
                checklist_type_code=code,
                permit_number=permit_number,
                permit_issued_at=permit_issued_at,
                is_absent=is_absent,
            )
        )
    if body.work_permits:
        await db.flush()

    # Создаём InspectionChecklist для каждого типа
    # Сначала найдём активные шаблоны по type_code
    template_map: dict[str, UUID] = {}
    for ct in checklist_types:
        if ct in template_map:
            continue
        template_stmt = select(Checklist).where(
            Checklist.type_code == ct,
            Checklist.is_active == True,
        ).order_by(Checklist.version.desc()).limit(1)
        latest = (await db.execute(template_stmt)).scalar_one_or_none()
        if latest:
            template_map[ct] = latest.id

    client_checklist_ids = body.client_checklist_ids or {}
    for ct in checklist_types:
        ic_client_uuid = client_checklist_ids.get(ct)
        ic_id = None
        if ic_client_uuid:
            try:
                ic_id = UUID(ic_client_uuid)
            except (ValueError, TypeError):
                ic_id = None
        ic = InspectionChecklist(
            id=ic_id if ic_id is not None else uuid.uuid4(),
            inspection_id=inspection.id,
            checklist_id=template_map.get(ct),
            checklist_type_code=ct,
            status=InspectionStatus.DRAFT,
            client_uuid=ic_client_uuid,
        )
        db.add(ic)

    await db.flush()
    await db.refresh(inspection)

    # Reload inspection with checklists eagerly loaded to avoid MissingGreenlet on serialization
    reload_stmt = select(Inspection).options(
        selectinload(Inspection.checklists)
        .selectinload(InspectionChecklist.answers)
        .selectinload(InspectionItemAnswer.photos),
    ).where(Inspection.id == inspection.id)
    reload_result = await db.execute(reload_stmt)
    inspection = reload_result.unique().scalar_one()

    return JSONResponse(content=_inspection_to_dict(inspection), status_code=201)


@router.patch("/{inspection_id}")
async def update_inspection(
    inspection_id: UUID,
    body: InspectionUpdate,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Обновить инспекцию."""
    inspection = await db.get(Inspection, inspection_id)
    if not inspection:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")

    await ensure_inspection_access(db, user, inspection, write=True)

    for field, value in body.model_dump(exclude_none=True).items():
        if field == "status" and value == InspectionStatus.IN_PROGRESS.value:
            inspection.started_at = inspection.started_at or datetime.now(timezone.utc).replace(tzinfo=None)
        if field == "contractor_organization_id":
            try:
                contractor_id = UUID(value) if value else None
            except (ValueError, TypeError):
                raise HTTPException(status_code=422, detail="Некорректный идентификатор подрядной организации")
            if contractor_id is not None:
                contractor = await db.get(ContractorOrganization, contractor_id)
                if contractor is None:
                    raise HTTPException(status_code=404, detail="Подрядная организация не найдена")
            setattr(inspection, field, contractor_id)
            continue
        if field == "department_id" and value:
            setattr(inspection, field, UUID(value))
            continue
        setattr(inspection, field, value)

    await db.flush()

    # Перезагружаем с eager-load, чтобы _inspection_to_dict не вызвал lazy-load (MissingGreenlet)
    reload_stmt = select(Inspection).options(
        selectinload(Inspection.checklists)
        .selectinload(InspectionChecklist.answers)
        .selectinload(InspectionItemAnswer.photos),
    ).where(Inspection.id == inspection.id)
    reload_result = await db.execute(reload_stmt)
    inspection = reload_result.unique().scalar_one()
    return JSONResponse(content=_inspection_to_dict(inspection))


@router.post("/{inspection_id}/start")
async def start_inspection(
    inspection_id: UUID,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Начать инспекцию (DRAFT → IN_PROGRESS)."""
    inspection = await db.get(Inspection, inspection_id)
    if not inspection:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")
    await ensure_inspection_access(db, user, inspection, write=True)
    transitioned = False
    if inspection.status == InspectionStatus.IN_PROGRESS.value:
        # Идемпотентный повтор: инспекция уже начата — возвращаем текущее состояние.
        pass
    elif inspection.status != InspectionStatus.DRAFT.value:
        raise HTTPException(status_code=400, detail="Можно начать только из черновика")
    else:
        transitioned = True
        inspection.status = InspectionStatus.IN_PROGRESS.value
        inspection.started_at = inspection.started_at or datetime.now(timezone.utc).replace(tzinfo=None)
    inspection.updated_at = datetime.now(timezone.utc)
    ic_values = {"status": inspection.status}
    if inspection.started_at:
        ic_values["started_at"] = inspection.started_at
    await db.execute(
        update(InspectionChecklist)
        .where(InspectionChecklist.inspection_id == inspection.id)
        .values(**ic_values)
    )
    await db.flush()
    await db.refresh(inspection)

    # Reload with eager loading
    reload_stmt = select(Inspection).options(
        selectinload(Inspection.checklists)
        .selectinload(InspectionChecklist.answers)
        .selectinload(InspectionItemAnswer.photos),
    ).where(Inspection.id == inspection.id)
    reload_result = await db.execute(reload_stmt)
    inspection = reload_result.unique().scalar_one()

    # Add checklist_name to each checklist
    for ic in inspection.checklists:
        template = await _resolve_template_for_ic(db, ic)
        if template:
            ic.checklist_name = template.name

    if transitioned:
        await dispatch_event(db, "inspection_started", inspection=inspection)

    return JSONResponse(content=_inspection_to_dict(inspection))


@router.post("/{inspection_id}/complete")
async def complete_inspection(
    inspection_id: UUID,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Завершить инспекцию (IN_PROGRESS → COMPLETED)."""
    inspection = await db.get(Inspection, inspection_id)
    if not inspection:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")
    await ensure_inspection_access(db, user, inspection, write=True)
    transitioned = False
    if inspection.status == InspectionStatus.COMPLETED.value:
        # Идемпотентный повтор завершения (например, после обрыва связи).
        pass
    elif inspection.status != InspectionStatus.IN_PROGRESS.value:
        raise HTTPException(status_code=409, detail="Можно завершить только инспекцию в статусе «В работе»")
    else:
        await _validate_inspection_completion(db, inspection)

        transitioned = True
        inspection.status = InspectionStatus.COMPLETED.value
        inspection.completed_at = datetime.now(timezone.utc).replace(tzinfo=None)
        inspection.updated_at = datetime.now(timezone.utc)
        await db.execute(
            update(InspectionChecklist)
            .where(InspectionChecklist.inspection_id == inspection.id)
            .values(
                status=InspectionStatus.COMPLETED.value,
                completed_at=inspection.completed_at,
            )
        )
    await db.flush()

    # Пересчитать score и нарушения по всем чек-листам инспекции перед фиксацией
    _, _, insp_violations, insp_score = await _recompute_inspection_totals(db, inspection.id)
    inspection.score = insp_score
    inspection.violations_count = insp_violations
    await db.flush()
    await db.refresh(inspection)

    # Reload with eager loading to avoid MissingGreenlet on serialization
    reload_stmt = select(Inspection).options(
        selectinload(Inspection.checklists)
        .selectinload(InspectionChecklist.answers)
        .selectinload(InspectionItemAnswer.photos),
    ).where(Inspection.id == inspection.id)
    reload_result = await db.execute(reload_stmt)
    inspection = reload_result.unique().scalar_one()

    # Add checklist_name to each checklist
    for ic in inspection.checklists:
        template = await _resolve_template_for_ic(db, ic)
        if template:
            ic.checklist_name = template.name

    if transitioned:
        await dispatch_event(db, "inspection_completed", inspection=inspection)

    return JSONResponse(content=_inspection_to_dict(inspection))


@router.delete("/all", status_code=200)
async def delete_all_inspections(
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Удалить все инспекции.

    Доступно только администратору с уровнем доступа «Все».
    Перед удалением удаляются файлы фото из MinIO и создаются tombstone-метки
    для delta-sync мобильных клиентов.
    """
    if not is_full_admin(user):
        raise HTTPException(
            status_code=403,
            detail="Удаление всех инспекций доступно только администратору с уровнем доступа «Все»",
        )

    inspections = (
        await db.execute(
            select(Inspection).options(
                selectinload(Inspection.checklists)
                .selectinload(InspectionChecklist.answers)
                .selectinload(InspectionItemAnswer.photos),
            )
        )
    ).unique().scalars().all()

    photo_urls = [
        photo.file_url
        for inspection in inspections
        for ic in (inspection.checklists or [])
        for answer in (ic.answers or [])
        for photo in (answer.photos or [])
    ]
    if photo_urls:
        media_service = MediaService()
        for file_url in photo_urls:
            await asyncio.to_thread(media_service.delete_photo, file_url)

    for inspection in inspections:
        await add_tombstone(
            db,
            "inspection",
            str(inspection.id),
            inspection=inspection,
            payload={"inspection_id": str(inspection.id)},
        )
        await db.delete(inspection)

    await db.flush()
    return JSONResponse(content={"deleted": len(inspections)})


@router.delete("/{inspection_id}", status_code=204)
async def delete_inspection(
    inspection_id: UUID,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Удалить инспекцию.

    Перед удалением записей из БД удаляем связанные файлы фото из MinIO,
    чтобы не оставлять «осиротевшие» объекты в хранилище.
    """
    inspection = await db.get(Inspection, inspection_id)
    if not inspection:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")

    await ensure_inspection_access(db, user, inspection, write=True)
    if not is_admin(user) and user.id not in (
        inspection.primary_inspector_id,
        inspection.secondary_inspector_id,
    ):
        raise HTTPException(
            status_code=403,
            detail="Удалить инспекцию может только её автор или администратор",
        )

    # Собираем file_url всех фото инспекции (answers -> checklists -> inspection)
    photo_stmt = (
        select(InspectionPhoto.file_url)
        .join(
            InspectionItemAnswer,
            InspectionPhoto.answer_id == InspectionItemAnswer.id,
        )
        .join(
            InspectionChecklist,
            InspectionItemAnswer.inspection_checklist_id == InspectionChecklist.id,
        )
        .where(InspectionChecklist.inspection_id == inspection.id)
    )
    photo_urls = [row[0] for row in (await db.execute(photo_stmt)).all()]

    if photo_urls:
        media_service = MediaService()
        for file_url in photo_urls:
            # delete_photo не бросает исключений — сбой удаления файла не блокирует удаление инспекции
            await asyncio.to_thread(media_service.delete_photo, file_url)

    await add_tombstone(
        db,
        "inspection",
        str(inspection.id),
        inspection=inspection,
        payload={"inspection_id": str(inspection.id)},
    )
    await db.delete(inspection)
    await db.flush()


# === Checklist Filler Endpoints ===

@router.get(
    "/{inspection_id}/checklists/{checklist_id}/questions",
    response_model=ChecklistQuestionsOut,
)
async def get_checklist_questions(
    inspection_id: UUID,
    checklist_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Получить вопросы чек-листа для инспекции с существующими ответами."""
    # 1. Найти InspectionChecklist по inspection_id + checklist_id
    ic_stmt = select(InspectionChecklist).where(
        InspectionChecklist.inspection_id == inspection_id,
        InspectionChecklist.id == UUID(checklist_id),
    )
    ic_result = await db.execute(ic_stmt)
    ic = ic_result.scalar_one_or_none()
    if not ic:
        raise HTTPException(
            status_code=404, detail="Инспекция-чек-лист не найден"
        )

    inspection = await db.get(Inspection, ic.inspection_id)
    if inspection is None:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")
    await ensure_inspection_access(db, user, inspection)

    # 2. Найти Checklist шаблон по checklist_id (это ID из inspection_checklists.checklist_id)
    # Но здесь checklist_id — это ID InspectionChecklist, нужно найти шаблон по type_code
    # Ищем активный шаблон по type_code
    template = await _resolve_template_for_ic(db, ic)
    if not template:
        raise HTTPException(
            status_code=404, detail="Шаблон чек-листа не найден"
        )

    # Зависимости пунктов шаблона (для автоответов на клиенте).
    dep_rows = await db.execute(
        select(ChecklistItemDependency).where(
            ChecklistItemDependency.checklist_id == template.id
        )
    )
    dependencies_payload = [
        {
            "id": str(dep.id),
            "checklist_id": str(dep.checklist_id),
            "trigger_item_id": str(dep.trigger_item_id),
            "dependent_item_id": str(dep.dependent_item_id),
            "trigger_status": dep.trigger_status,
            "auto_status": dep.auto_status,
            "auto_na_subtype": dep.auto_na_subtype,
        }
        for dep in dep_rows.scalars().all()
    ]

    # 3. Загрузить все секции и вопросы шаблона
    sections_stmt = (
        select(ChecklistSection)
        .where(ChecklistSection.checklist_id == template.id)
        .options(
            selectinload(ChecklistSection.items),
        )
        .order_by(ChecklistSection.order_index)
    )
    sections_result = await db.execute(sections_stmt)
    sections = sections_result.scalars().all()

    # Build lookup dicts for item children via separate IN queries
    # (Never assign to ORM relationship attributes — triggers lazy-load MissingGreenlet)
    item_ids = [item.id for section in sections for item in section.items] if sections else []

    nr_by_item: dict = {}
    fl_by_item: dict = {}
    te_by_item: dict = {}

    if item_ids:
        # Load normative_refs (list)
        nr_result = await db.execute(select(ChecklistNormativeRef).where(ChecklistNormativeRef.item_id.in_(item_ids)))
        for nr in nr_result.scalars().all():
            nr_by_item.setdefault(nr.item_id, []).append({
                "id": str(nr.id),
                "item_id": str(nr.item_id),
                "normative_doc": nr.normative_doc,
                "normative_clause": nr.normative_clause,
                "normative_text": nr.normative_text,
            })
        import logging
        logging.warning(f"DEBUG: {len(item_ids)} items, {len(nr_by_item)} items with refs, sample keys={list(nr_by_item.keys())[:2]}")

        # Load flags (scalar)
        fl_result = await db.execute(select(ChecklistItemFlags).where(ChecklistItemFlags.item_id.in_(item_ids)))
        for r in fl_result.scalars().all():
            fl_by_item[r.item_id] = {
                "id": str(r.id),
                "item_id": str(r.item_id),
                "stop_work": r.stop_work,
                "gross_violation": r.gross_violation,
                "safety_rule_id": str(r.safety_rule_id) if r.safety_rule_id else None,
                "photo_required_yes": r.photo_required_yes,
                "photo_required_no": r.photo_required_no,
                "allow_na": r.allow_na,
            }

        # Load time_estimate (scalar)
        te_result = await db.execute(select(ChecklistItemTimeEstimate).where(ChecklistItemTimeEstimate.item_id.in_(item_ids)))
        for r in te_result.scalars().all():
            te_by_item[r.item_id] = {
                "id": str(r.id),
                "item_id": str(r.item_id),
                "estimated_seconds": r.estimated_seconds,
                "weight": r.weight,
            }

    # 4. Загрузить существующие ответы для этого InspectionChecklist (с фото)
    answers_stmt = (
        select(InspectionItemAnswer)
        .where(InspectionItemAnswer.inspection_checklist_id == ic.id)
        .options(selectinload(InspectionItemAnswer.photos))
    )
    answers_result = await db.execute(answers_stmt)
    answers = answers_result.scalars().all()

    answers_by_item = {a.checklist_item_id: _answer_to_dict(a) for a in answers}

    # 5. Сгруппировать по секциям — build dicts from pre-loaded data
    group_sections: dict[str, SectionGroupOut] = {}
    all_questions: List[ChecklistQuestionOut] = []

    for sec_idx, section in enumerate(sections, start=1):
        section_qs = []
        for item_idx, item in enumerate(
            sorted(section.items, key=lambda x: x.order_index), start=1
        ):
            existing_answer = answers_by_item.get(item.id)
            refs = nr_by_item.get(item.id, [])
            question_out = ChecklistQuestionOut(
                item_id=item.id,
                section_name=section.name,
                section_order=section.order_index,
                question=item.question,
                order_index=item.order_index,
                item_number=f"{sec_idx}.{item_idx}",
                category=item.category,
                flags=fl_by_item.get(item.id),
                normative_refs=refs,
                time_estimate=te_by_item.get(item.id),
                answer=existing_answer,
            )
            section_qs.append(question_out)

        section_group = SectionGroupOut(
            section_id=section.id,
            section_name=section.name,
            order_index=section.order_index,
            description=section.description,
            questions=section_qs,
        )
        group_sections[str(section.id)] = section_group
        all_questions.extend(section_qs)

    # Сортируем вопросы по order_index внутри секций, затем секции по order_index
    for sg in group_sections.values():
        sg.questions.sort(key=lambda q: q.order_index)
    sorted_sections = sorted(
        group_sections.values(), key=lambda sg: sg.order_index
    )

    return ChecklistQuestionsOut(
        checklist_id=ic.id,
        checklist_type_code=ic.checklist_type_code,
        checklist_name=template.name,
        sections=sorted_sections,
        dependencies=dependencies_payload,
    )


@router.post(
    "/checklists/{checklist_id}/answers",
    response_model=AnswerSaveResponse,
)
async def save_checklist_answers(
    checklist_id: str,  # это InspectionChecklist.id
    body: AnswerSaveRequest,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Сохранить один или несколько ответов для чек-листа инспекции."""
    # 1. Найти InspectionChecklist
    ic_stmt = select(InspectionChecklist).where(
        InspectionChecklist.id == UUID(checklist_id)
    )
    ic_result = await db.execute(ic_stmt)
    ic = ic_result.scalar_one_or_none()
    if not ic:
        raise HTTPException(
            status_code=404, detail="Инспекция-чек-лист не найден"
        )

    # 1b. Редактировать ответы можно только у инспекции «В работе».
    inspection = await db.get(Inspection, ic.inspection_id)
    if inspection is None:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")
    if inspection.status != InspectionStatus.IN_PROGRESS.value:
        raise HTTPException(
            status_code=409,
            detail="Редактирование доступно только для инспекции в статусе «В работе»",
        )

    await ensure_inspection_access(db, user, inspection, write=True)

    # 1c. Правила ответов и принадлежность пункта шаблону этой инспекции
    template = await _resolve_template_for_ic(db, ic)
    if template is None:
        raise HTTPException(status_code=404, detail="Шаблон чек-листа не найден")

    allowed_rows = await db.execute(
        select(ChecklistItem.id).where(
            ChecklistItem.section_id.in_(
                select(ChecklistSection.id).where(ChecklistSection.checklist_id == template.id)
            )
        )
    )
    allowed_ids = {row[0] for row in allowed_rows.all()}

    for ans_data in body.answers:
        item_id = UUID(ans_data.checklist_item_id)
        if item_id not in allowed_ids:
            raise HTTPException(
                status_code=422,
                detail="Пункт не принадлежит шаблону этой инспекции",
            )
        if (
            ans_data.status == "fail"
            and not ans_data.is_auto
            and not (ans_data.comment or "").strip()
        ):
            raise HTTPException(
                status_code=422,
                detail="Для ответа «нарушение» обязателен комментарий",
            )
        if ans_data.status == "na" and not ans_data.na_subtype:
            raise HTTPException(
                status_code=422,
                detail="Для ответа «не применимо» укажите причину",
            )
        if ans_data.status == "pass" and ans_data.na_subtype:
            raise HTTPException(
                status_code=422,
                detail="Для ответа «пройдено» причина неприменимости не указывается",
            )

    # 2. Для каждого ответа: найти существующий или создать новый.
    # Сначала проверяем конфликты версий, ничего не изменяя в БД.
    existing_by_item: dict = {}
    item_ids = [UUID(a.checklist_item_id) for a in body.answers]
    if item_ids:
        existing_rows = await db.execute(
            select(InspectionItemAnswer).where(
                InspectionItemAnswer.inspection_checklist_id == ic.id,
                InspectionItemAnswer.checklist_item_id.in_(item_ids),
            )
        )
        for row in existing_rows.scalars().all():
            existing_by_item[row.checklist_item_id] = row

    conflicts = []
    for ans_data in body.answers:
        existing = existing_by_item.get(UUID(ans_data.checklist_item_id))
        # Автоответы пересчитываются сервером и не участвуют в конфликтах.
        if existing is None or ans_data.force or ans_data.is_auto:
            continue
        if (
            ans_data.base_updated_at is not None
            and existing.updated_at is not None
            and _as_aware_utc(existing.updated_at)
            > _as_aware_utc(ans_data.base_updated_at)
        ):
            conflicts.append({
                "checklist_item_id": ans_data.checklist_item_id,
                "server": _answer_to_dict(existing, include_photos=False),
                "client": {
                    "status": ans_data.status,
                    "na_subtype": ans_data.na_subtype,
                    "comment": ans_data.comment,
                    "client_answer_id": ans_data.client_answer_id,
                    "client_updated_at": (
                        ans_data.client_updated_at.isoformat()
                        if ans_data.client_updated_at
                        else None
                    ),
                },
            })
    if conflicts:
        raise HTTPException(
            status_code=409,
            detail={
                "error": "ANSWER_CONFLICT",
                "message": (
                    "Ответ был изменён на сервере. Выберите, как разрешить конфликт."
                ),
                "conflicts": conflicts,
            },
        )

    answer_map: dict = {}
    now_utc = datetime.now(timezone.utc).replace(tzinfo=None)
    for ans_data in body.answers:
        item_uuid = UUID(ans_data.checklist_item_id)
        existing = existing_by_item.get(item_uuid)
        if existing is None and ans_data.client_answer_id:
            # Повторная отправка уже созданного ответа с тем же ключом
            # идемпотентности (например, после обрыва связи).
            replay = await db.execute(
                select(InspectionItemAnswer).where(
                    InspectionItemAnswer.inspection_checklist_id == ic.id,
                    InspectionItemAnswer.client_answer_id == ans_data.client_answer_id,
                )
            )
            existing = replay.scalar_one_or_none()

        if existing is not None:
            same_replay = (
                ans_data.client_answer_id is not None
                and existing.client_answer_id == ans_data.client_answer_id
                and existing.status == ans_data.status
                and existing.na_subtype == ans_data.na_subtype
                and (existing.comment or None) == (ans_data.comment or None)
                and existing.checklist_item_id == item_uuid
            )
            if not same_replay:
                existing.status = ans_data.status
                existing.na_subtype = ans_data.na_subtype
                existing.comment = ans_data.comment
                existing.answered_at = (
                    _to_naive_utc(ans_data.client_updated_at)
                    or now_utc
                )
                existing.is_offline = ans_data.is_offline
                existing.is_auto = ans_data.is_auto
                existing.synced_at = now_utc
                if ans_data.client_answer_id:
                    existing.client_answer_id = ans_data.client_answer_id
            # При совпадении идемпотентного ключа ответ уже на сервере —
            # повторная отправка не меняет данные.
            answer_map[ans_data.checklist_item_id] = existing
        else:
            new_answer = InspectionItemAnswer(
                inspection_checklist_id=ic.id,
                checklist_item_id=item_uuid,
                status=ans_data.status,
                na_subtype=ans_data.na_subtype,
                comment=ans_data.comment,
                answered_at=_to_naive_utc(ans_data.client_updated_at) or now_utc,
                is_offline=ans_data.is_offline,
                synced_at=now_utc,
                client_answer_id=ans_data.client_answer_id,
                is_auto=ans_data.is_auto,
            )
            db.add(new_answer)
            answer_map[ans_data.checklist_item_id] = new_answer

    await db.flush()

    # Пересчитать и применить автоответы зависимостей шаблона.
    auto_answers = await _apply_dependency_rules(db, inspection, ic, template)
    for item_id, auto_answer in auto_answers.items():
        if auto_answer.id:
            answer_map[item_id] = auto_answer
    await db.flush()

    # Соответствие checklist_item_id -> answer_id (для прикрепления фото на клиенте)
    answer_ids = {item_id: str(a.id) for item_id, a in answer_map.items() if a.id}

    # Актуальные версии ответов с сервера — чтобы клиент не получал ложный
    # конфликт из-за расхождения часов устройства и сервера.
    answer_updated_at: Dict[str, str] = {}
    if answer_ids:
        version_rows = await db.execute(
            select(
                InspectionItemAnswer.id,
                InspectionItemAnswer.updated_at,
            ).where(InspectionItemAnswer.id.in_([a.id for a in answer_map.values() if a.id]))
        )
        versions = {row[0]: row[1] for row in version_rows.all()}
        for item_id, answer in answer_map.items():
            version = versions.get(answer.id)
            if version is not None:
                answer_updated_at[item_id] = version.isoformat()

    # 3. Пересчитать score и violations
    all_answers_stmt = select(InspectionItemAnswer).where(
        InspectionItemAnswer.inspection_checklist_id == ic.id
    )
    all_answers_result = await db.execute(all_answers_stmt)
    all_answers = all_answers_result.scalars().all()

    total_answered = len(all_answers)
    item_section = await _item_section_map(db, template)
    passed_count, failed_count = count_outcomes(all_answers, item_section)
    violations_count = count_violations(all_answers)

    score = calculate_score(passed_count, failed_count)

    # 4. Проверить warnings — batch-load flags для всех отвеченных пунктов
    warnings: List[str] = []
    answered_item_ids = [a.checklist_item_id for a in all_answers]
    flags_by_item: dict = {}
    if answered_item_ids:
        items_result = await db.execute(
            select(ChecklistItem).options(selectinload(ChecklistItem.flags)).where(
                ChecklistItem.id.in_(answered_item_ids)
            )
        )
        for item in items_result.scalars().all():
            if item.flags:
                flags_by_item[item.id] = item.flags
                if item.flags.stop_work and "Остановка работ!" not in warnings:
                    warnings.append("Остановка работ!")
                if item.flags.gross_violation and "Грубое нарушение!" not in warnings:
                    warnings.append("Грубое нарушение!")

    # 4.1 Проверка обязательных фото (по флагам пункта и статусу ответа)
    answers_with_photos: set = set()
    if all_answers:
        photo_result = await db.execute(
            select(InspectionPhoto.answer_id).where(
                InspectionPhoto.answer_id.in_([a.id for a in all_answers])
            )
        )
        answers_with_photos = {row[0] for row in photo_result.all()}

    missing_photo = False
    for a in all_answers:
        flags = flags_by_item.get(a.checklist_item_id)
        photo_required = False
        if flags is not None:
            if a.status == AnswerStatus.PASS.value and flags.photo_required_yes:
                photo_required = True
            if a.status == AnswerStatus.FAIL.value and flags.photo_required_no:
                photo_required = True
        if photo_required and a.id not in answers_with_photos:
            missing_photo = True
            break
    if missing_photo and "Не прикреплено фото к обязательным пунктам" not in warnings:
        warnings.append("Не прикреплено фото к обязательным пунктам")

    if total_answered > 0:
        # Нужно узнать общее количество вопросов
        # Загружаем шаблон по type_code
        template = await _resolve_template_for_ic(db, ic)
        if template:
            total_items_stmt = select(func.count()).select_from(ChecklistItem).where(
                ChecklistItem.section_id.in_(
                    select(ChecklistSection.id).where(
                        ChecklistSection.checklist_id == template.id
                    )
                )
            )
            total_items_result = await db.execute(total_items_stmt)
            total_count = total_items_result.scalar_one()
            if total_answered < total_count:
                if "Не все вопросы отвечены" not in warnings:
                    warnings.append("Не все вопросы отвечены")
        else:
            total_count = total_answered
    else:
        total_count = total_answered

    await db.flush()

    # 5. Агрегировать score и нарушения по ВСЕМ чек-листам инспекции
    #    (иначе последний сохранённый чек-лист перезаписывает общий счётчик)
    _, _, insp_violations, insp_score = await _recompute_inspection_totals(
        db, ic.inspection_id
    )
    insp_stmt = select(Inspection).where(Inspection.id == ic.inspection_id)
    insp_result = await db.execute(insp_stmt)
    inspection = insp_result.scalar_one_or_none()
    if inspection:
        inspection.score = insp_score
        inspection.violations_count = insp_violations
        # Отмечаем изменение содержимого инспекции для delta-sync мобильных.
        inspection.updated_at = datetime.now(timezone.utc)

    await db.flush()

    submitted_item_ids = {UUID(a.checklist_item_id) for a in body.answers}
    critical_labels: List[str] = []
    for answer in all_answers:
        if answer.checklist_item_id not in submitted_item_ids:
            continue
        if answer.status != AnswerStatus.FAIL.value:
            continue
        flags = flags_by_item.get(answer.checklist_item_id)
        if flags is None:
            continue
        if flags.stop_work and "Остановка работ" not in critical_labels:
            critical_labels.append("Остановка работ")
        if flags.gross_violation and "Грубое нарушение" not in critical_labels:
            critical_labels.append("Грубое нарушение")
    if critical_labels and inspection is not None:
        await dispatch_event(
            db,
            "inspection_critical_violation",
            inspection=inspection,
            context={"violation_labels": ", ".join(critical_labels)},
        )

    return AnswerSaveResponse(
        score=insp_score,
        violations_count=insp_violations,
        answered_count=total_answered,
        total_count=total_count,
        warnings=warnings,
        answer_ids=answer_ids,
        answer_updated_at=answer_updated_at,
    )


@router.delete("/checklists/{checklist_id}/answers/{item_id}", status_code=204)
async def delete_checklist_answer(
    checklist_id: str,
    item_id: UUID,
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Удалить (отменить) ответ на пункт чек-листа.

    Ответ можно удалить только у инспекции «В работе»; score и количество
    нарушений пересчитываются сразу. Фото ответа удаляются из БД и MinIO.
    """
    try:
        ic = await db.get(InspectionChecklist, UUID(checklist_id))
    except ValueError:
        raise HTTPException(status_code=422, detail="Некорректный checklist_id")
    if not ic:
        raise HTTPException(status_code=404, detail="Инспекция-чек-лист не найдена")

    inspection = await db.get(Inspection, ic.inspection_id)
    if inspection is None:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")
    if inspection.status != InspectionStatus.IN_PROGRESS.value:
        raise HTTPException(
            status_code=409,
            detail="Удалять ответы можно только у инспекции в статусе «В работе»",
        )
    await ensure_inspection_access(db, user, inspection, write=True)

    result = await db.execute(
        select(InspectionItemAnswer).where(
            InspectionItemAnswer.inspection_checklist_id == ic.id,
            InspectionItemAnswer.checklist_item_id == item_id,
        )
    )
    answer = result.scalar_one_or_none()
    if answer is None:
        raise HTTPException(status_code=404, detail="Ответ не найден")
    if answer.is_auto:
        raise HTTPException(
            status_code=409,
            detail="Ответ установлен автоматически по зависимости и не может быть удалён",
        )

    photos = (await db.execute(
        select(InspectionPhoto).where(InspectionPhoto.answer_id == answer.id)
    )).scalars().all()

    await add_tombstone(
        db,
        "answer",
        str(answer.id),
        inspection=inspection,
        payload={
            "inspection_id": str(inspection.id),
            "inspection_checklist_id": str(ic.id),
            "checklist_item_id": str(answer.checklist_item_id),
            "client_answer_id": answer.client_answer_id,
        },
    )

    media_service = MediaService()
    for photo in photos:
        await add_tombstone(
            db,
            "photo",
            str(photo.id),
            inspection=inspection,
            payload={"answer_id": str(answer.id), "inspection_id": str(inspection.id)},
        )
        await asyncio.to_thread(media_service.delete_photo, photo.file_url)
        await db.delete(photo)
    await db.delete(answer)
    await db.flush()

    # Удаление триггера снимает зависимые автоответы.
    template = await _resolve_template_for_ic(db, ic)
    if template is not None:
        await _apply_dependency_rules(db, inspection, ic, template)
    await db.flush()

    _, _, violations, score = await _recompute_inspection_totals(db, ic.inspection_id)
    inspection.score = score
    inspection.violations_count = violations
    inspection.updated_at = datetime.now(timezone.utc)
    await db.flush()

