"""Мобильные офлайн-эндпоинты: bootstrap и delta-sync."""

from datetime import datetime, timezone
from typing import Any, Dict, List, Optional
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query
from fastapi.responses import JSONResponse
from sqlalchemy import and_, or_, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from ...api.deps import (
    accessible_organization_ids,
    enterprise_scope_condition,
    get_current_user_full,
    inspection_scope_condition,
    is_admin,
    ensure_inspection_access,
    user_enterprise_ids,
    user_org_ids,
)
from ...core.dependencies import get_db
from ...models.checklist import (
    Checklist,
    ChecklistItem,
    ChecklistItemFlags,
    ChecklistItemTimeEstimate,
    ChecklistNormativeRef,
    ChecklistSection,
    GlobalSafetyRule,
)
from ...models.checklist_type import ChecklistType
from ...models.inspection import (
    Enterprise,
    Inspection,
    InspectionChecklist,
    InspectionItemAnswer,
    InspectionPhoto,
    SubDepartment,
)
from ...models.organization import Organization, ContractorOrganization
from ...models.sync import SyncTombstone
from ...services.auth_service import AuthService
from .checklists import _load_dependencies_by_checklist
from .inspections import _inspection_to_dict

router = APIRouter(prefix="/mobile")


def _iso(value: Optional[datetime]) -> Optional[str]:
    if value is None:
        return None
    if value.tzinfo is None:
        value = value.replace(tzinfo=timezone.utc)
    return value.isoformat()


def _parse_since(value: Optional[str]) -> Optional[datetime]:
    if value is None or value.strip() == "":
        return None
    try:
        dt = datetime.fromisoformat(value.strip().replace("Z", "+00:00"))
    except ValueError:
        raise HTTPException(status_code=422, detail="Некорректный параметр since")
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def _user_payload(user) -> Dict[str, Any]:
    (
        scope_level,
        organization_id,
        enterprise_id,
        department_id,
        contractor_organization_id,
    ) = AuthService._compute_scope(user)
    return {
        "id": str(user.id),
        "email": user.email,
        "full_name": user.full_name,
        "manager_email": user.manager_email,
        "is_active": user.is_active,
        "roles": [ur.role for ur in (user.user_roles or [])],
        "user_roles": [
            {
                "id": str(ur.id),
                "role": ur.role,
                "enterprise_id": str(ur.enterprise_id) if ur.enterprise_id else None,
                "organization_id": str(ur.organization_id) if ur.organization_id else None,
                "department_id": str(ur.department_id) if ur.department_id else None,
                "contractor_organization_id": (
                    str(ur.contractor_organization_id)
                    if getattr(ur, "contractor_organization_id", None)
                    else None
                ),
                "scope_level": ur.scope_level,
            }
            for ur in (user.user_roles or [])
        ],
        "scope_level": scope_level,
        "organization_id": organization_id,
        "enterprise_id": enterprise_id,
        "department_id": department_id,
        "contractor_organization_id": contractor_organization_id,
    }


def _template_to_dict(template: Checklist, dependencies: Optional[List[Dict[str, Any]]] = None) -> Dict[str, Any]:
    sections_payload = []
    for sec in sorted(template.sections or [], key=lambda s: s.order_index):
        items_payload = []
        for item in sorted(sec.items or [], key=lambda i: i.order_index):
            flags = item.flags
            flags_payload = None
            if flags is not None:
                flags_payload = {
                    "id": str(flags.id),
                    "stop_work": flags.stop_work,
                    "gross_violation": flags.gross_violation,
                    "safety_rule_id": str(flags.safety_rule_id) if flags.safety_rule_id else None,
                    "photo_required_yes": flags.photo_required_yes,
                    "photo_required_no": flags.photo_required_no,
                    "allow_na": flags.allow_na,
                }
            refs = [
                {
                    "id": str(r.id),
                    "item_id": str(r.item_id),
                    "normative_doc": r.normative_doc,
                    "normative_clause": r.normative_clause,
                    "normative_text": r.normative_text,
                }
                for r in (item.normative_refs or [])
            ]
            te = item.time_estimate
            te_payload = None
            if te is not None:
                te_payload = {
                    "id": str(te.id),
                    "item_id": str(te.item_id),
                    "estimated_seconds": te.estimated_seconds,
                    "weight": te.weight,
                }
            items_payload.append({
                "id": str(item.id),
                "question": item.question,
                "order_index": item.order_index,
                "category": item.category,
                "flags": flags_payload,
                "normative_refs": refs,
                "time_estimate": te_payload,
            })
        sections_payload.append({
            "id": str(sec.id),
            "name": sec.name,
            "order_index": sec.order_index,
            "description": sec.description,
            "items": items_payload,
        })
    return {
        "id": str(template.id),
        "name": template.name,
        "type_code": template.type_code,
        "version": template.version,
        "is_active": template.is_active,
        "enterprise_id": str(template.enterprise_id) if template.enterprise_id else None,
        "organization_id": str(template.organization_id) if template.organization_id else None,
        "updated_at": _iso(getattr(template, "updated_at", None)),
        "sections": sections_payload,
        "dependencies": dependencies or [],
    }


def _enterprise_payload(e: Enterprise) -> Dict[str, Any]:
    return {
        "id": str(e.id),
        "name": e.name,
        "address": e.address,
        "is_active": e.is_active,
        "organization_id": str(e.organization_id) if e.organization_id else None,
        "updated_at": _iso(getattr(e, "updated_at", None)),
    }


def _organization_payload(o: Organization) -> Dict[str, Any]:
    return {
        "id": str(o.id),
        "name": o.name,
        "address": getattr(o, "address", None),
        "is_active": o.is_active,
        "updated_at": _iso(getattr(o, "updated_at", None)),
    }


def _contractor_payload(c: ContractorOrganization) -> Dict[str, Any]:
    return {
        "id": str(c.id),
        "name": c.name,
        "address": c.address,
        "inn": getattr(c, "inn", None),
        "responsible_person": getattr(c, "responsible_person", None),
        "phone": getattr(c, "phone", None),
        "email": getattr(c, "email", None),
        "is_active": c.is_active,
        "updated_at": _iso(getattr(c, "updated_at", None)),
    }


def _department_payload(d: SubDepartment) -> Dict[str, Any]:
    return {
        "id": str(d.id),
        "name": d.name,
        "enterprise_id": str(d.enterprise_id),
        "parent_id": str(d.parent_id) if d.parent_id else None,
        "order_index": d.order_index,
        "is_active": d.is_active,
        "updated_at": _iso(getattr(d, "updated_at", None)),
    }


def _checklist_type_payload(t: ChecklistType) -> Dict[str, Any]:
    return {
        "id": str(t.id),
        "code": t.code,
        "name": t.name,
        "description": t.description,
        "is_active": t.is_active,
        "order_index": t.order_index,
        "updated_at": _iso(getattr(t, "updated_at", None)),
    }


def _photo_payload(photo: InspectionPhoto, inspection_id: UUID | None = None) -> Dict[str, Any]:
    data = {
        "id": str(photo.id),
        "answer_id": str(photo.answer_id),
        "file_url": photo.file_url,
        "file_size": photo.file_size,
        "mime_type": photo.mime_type,
        "latitude": photo.latitude,
        "longitude": photo.longitude,
        "checksum": getattr(photo, "checksum", None),
        "updated_at": _iso(getattr(photo, "updated_at", None)),
    }
    if inspection_id is not None:
        data["inspection_id"] = str(inspection_id)
    return data


async def _accessible_enterprise_ids(db: AsyncSession, user) -> Optional[set]:
    if is_admin(user):
        return None
    cond = await enterprise_scope_condition(user)
    stmt = select(Enterprise.id)
    if cond is not None:
        stmt = stmt.where(cond)
    return {row[0] for row in (await db.execute(stmt)).all()}


async def _accessible_org_ids(db: AsyncSession, user) -> Optional[set]:
    ids = await accessible_organization_ids(db, user)
    if ids is None:
        return None
    return set(ids)


def _template_visibility_condition(user, ent_ids, org_ids, referenced_ids):
    if is_admin(user):
        return None
    clauses = [
        and_(Checklist.enterprise_id.is_(None), Checklist.organization_id.is_(None))
    ]
    if ent_ids:
        clauses.append(Checklist.enterprise_id.in_(ent_ids))
    if org_ids:
        clauses.append(Checklist.organization_id.in_(org_ids))
    if referenced_ids:
        clauses.append(Checklist.id.in_(referenced_ids))
    return or_(*clauses)


async def _load_inspections(
    db: AsyncSession,
    user,
    *,
    since: Optional[datetime] = None,
    inspection_id: Optional[UUID] = None,
    changed_only: bool = False,
) -> List[Inspection]:
    stmt = select(Inspection).options(
        selectinload(Inspection.checklists)
        .selectinload(InspectionChecklist.answers)
        .selectinload(InspectionItemAnswer.photos),
    )
    scope_condition = await inspection_scope_condition(db, user)
    conditions = []
    if scope_condition is not None:
        conditions.append(scope_condition)
    if inspection_id is not None:
        conditions.append(Inspection.id == inspection_id)
    if changed_only and since is not None:
        changed = [Inspection.updated_at >= since]
        changed.append(
            Inspection.id.in_(
                select(InspectionChecklist.inspection_id).where(
                    InspectionChecklist.updated_at >= since
                )
            )
        )
        changed.append(
            Inspection.id.in_(
                select(InspectionChecklist.inspection_id)
                .join(
                    InspectionItemAnswer,
                    InspectionItemAnswer.inspection_checklist_id == InspectionChecklist.id,
                )
                .where(InspectionItemAnswer.updated_at >= since)
            )
        )
        changed.append(
            Inspection.id.in_(
                select(InspectionChecklist.inspection_id)
                .join(
                    InspectionItemAnswer,
                    InspectionItemAnswer.inspection_checklist_id == InspectionChecklist.id,
                )
                .join(
                    InspectionPhoto,
                    InspectionPhoto.answer_id == InspectionItemAnswer.id,
                )
                .where(InspectionPhoto.updated_at >= since)
            )
        )
        conditions.append(or_(*changed))
    if conditions:
        stmt = stmt.where(*conditions)
    stmt = stmt.order_by(Inspection.created_at.asc())
    result = await db.execute(stmt)
    return list(result.unique().scalars().all())


async def _load_templates(
    db: AsyncSession,
    user,
    ent_ids,
    org_ids,
    referenced_ids: set,
    *,
    since: Optional[datetime] = None,
    changed_only: bool = False,
) -> List[Checklist]:
    stmt = select(Checklist).options(
        selectinload(Checklist.sections)
        .selectinload(ChecklistSection.items)
        .selectinload(ChecklistItem.normative_refs),
        selectinload(Checklist.sections)
        .selectinload(ChecklistSection.items)
        .selectinload(ChecklistItem.flags),
        selectinload(Checklist.sections)
        .selectinload(ChecklistSection.items)
        .selectinload(ChecklistItem.time_estimate),
    )
    conditions = []
    vis = _template_visibility_condition(user, ent_ids, org_ids, referenced_ids)
    if vis is not None:
        conditions.append(vis)
    if changed_only and since is not None:
        # Активные шаблоны отправляем всегда (даже без изменений после since):
        # клиент должен гарантированно получать актуальные пункты, флаги и
        # зависимости, в т.ч. после обновления приложения.
        template_clauses = [
            Checklist.updated_at >= since,
            Checklist.is_active == True,
        ]
        if referenced_ids:
            template_clauses.append(Checklist.id.in_(referenced_ids))
        conditions.append(or_(*template_clauses))
    elif not changed_only:
        conditions.append(or_(Checklist.is_active == True, Checklist.id.in_(referenced_ids)) if referenced_ids else Checklist.is_active == True)
    if conditions:
        stmt = stmt.where(*conditions)
    stmt = stmt.order_by(Checklist.name.asc(), Checklist.version.desc())
    result = await db.execute(stmt)
    return list(result.unique().scalars().all())


async def _visible_tombstones(
    db: AsyncSession,
    user,
    since: datetime,
    inspection_id: Optional[UUID] = None,
) -> List[SyncTombstone]:
    stmt = select(SyncTombstone).where(SyncTombstone.deleted_at >= since)
    if inspection_id is not None:
        stmt = stmt.where(SyncTombstone.inspection_id == inspection_id)
    stmt = stmt.order_by(SyncTombstone.deleted_at.asc())
    rows = list((await db.execute(stmt)).scalars().all())
    if is_admin(user) or not rows:
        return rows

    allowed_enterprise_ids = set(await _accessible_enterprise_ids(db, user) or set())
    org_ids = await _accessible_org_ids(db, user) or set()
    if org_ids:
        org_ent_rows = await db.execute(
            select(Enterprise.id).where(Enterprise.organization_id.in_(org_ids))
        )
        allowed_enterprise_ids |= {row[0] for row in org_ent_rows.all()}

    tomb_inspection_ids = {r.inspection_id for r in rows if r.inspection_id}
    accessible_inspection_ids: set = set()
    if tomb_inspection_ids:
        scope_condition = await inspection_scope_condition(db, user)
        stmt_insp = select(Inspection.id).where(Inspection.id.in_(tomb_inspection_ids))
        if scope_condition is not None:
            stmt_insp = stmt_insp.where(scope_condition)
        accessible_inspection_ids = {row[0] for row in (await db.execute(stmt_insp)).all()}

    visible: List[SyncTombstone] = []
    for row in rows:
        if row.entity_type == "template":
            visible.append(row)
            continue
        if row.enterprise_id and row.enterprise_id in allowed_enterprise_ids:
            visible.append(row)
            continue
        if row.inspection_id and row.inspection_id in accessible_inspection_ids:
            visible.append(row)
            continue
        payload = row.payload_json or ""
        if str(user.id) in payload:
            visible.append(row)
    return visible


def _deleted_payload(tombstones: List[SyncTombstone]) -> Dict[str, Any]:
    import json

    deleted = {
        "templates": [],
        "inspections": [],
        "checklists": [],
        "answers": [],
        "photos": [],
    }
    for t in tombstones:
        payload: Dict[str, Any] = {}
        if t.payload_json:
            try:
                payload = json.loads(t.payload_json)
            except (ValueError, TypeError):
                payload = {}
        if t.entity_type == "template":
            deleted["templates"].append(t.entity_id)
        elif t.entity_type == "inspection":
            deleted["inspections"].append(t.entity_id)
        elif t.entity_type == "checklist":
            deleted["checklists"].append(t.entity_id)
        elif t.entity_type == "answer":
            deleted["answers"].append({
                "id": t.entity_id,
                "inspection_checklist_id": payload.get("inspection_checklist_id"),
                "checklist_item_id": payload.get("checklist_item_id"),
                "client_answer_id": payload.get("client_answer_id"),
            })
        elif t.entity_type == "photo":
            deleted["photos"].append({
                "id": t.entity_id,
                "answer_id": payload.get("answer_id"),
            })
    return deleted


def _tombstone_payload(t: SyncTombstone) -> Dict[str, Any]:
    import json

    payload = None
    if t.payload_json:
        try:
            payload = json.loads(t.payload_json)
        except (ValueError, TypeError):
            payload = None
    return {
        "entity_type": t.entity_type,
        "entity_id": t.entity_id,
        "inspection_id": str(t.inspection_id) if t.inspection_id else None,
        "deleted_at": _iso(t.deleted_at),
        "payload": payload,
    }


async def _build_payload(
    db: AsyncSession,
    user,
    *,
    since: Optional[datetime] = None,
    inspection_id: Optional[UUID] = None,
    include_user: bool = False,
) -> Dict[str, Any]:
    server_time = datetime.now(timezone.utc)
    changed_only = since is not None

    ent_ids = await _accessible_enterprise_ids(db, user)
    org_ids = await _accessible_org_ids(db, user)

    # Инспекции и фото (с учётом scope).
    inspections = await _load_inspections(
        db, user, since=since, inspection_id=inspection_id, changed_only=changed_only
    )

    referenced_template_ids = {
        ic.checklist_id
        for insp in inspections
        for ic in (insp.checklists or [])
        if ic.checklist_id
    }

    # Шаблоны.
    templates = await _load_templates(
        db,
        user,
        ent_ids,
        org_ids,
        referenced_template_ids,
        since=since,
        changed_only=changed_only,
    )
    deps_by_template = await _load_dependencies_by_checklist(
        db, [t.id for t in templates]
    )
    template_names = {t.id: t.name for t in templates}
    missing_template_ids = referenced_template_ids - set(template_names)
    if missing_template_ids:
        rows = await db.execute(
            select(Checklist.id, Checklist.name).where(Checklist.id.in_(missing_template_ids))
        )
        for tid, name in rows.all():
            template_names[tid] = name

    inspections_payload = []
    photos_by_id: Dict[str, Dict[str, Any]] = {}
    for insp in inspections:
        item = _inspection_to_dict(insp)
        for cl in item.get("checklists", []):
            if not cl.get("checklist_name"):
                template_id = cl.get("checklist_id")
                if template_id:
                    try:
                        cl["checklist_name"] = template_names.get(UUID(template_id))
                    except (ValueError, TypeError):
                        cl["checklist_name"] = None
        for ic in (insp.checklists or []):
            for answer in (ic.answers or []):
                for photo in (answer.photos or []):
                    photos_by_id[str(photo.id)] = _photo_payload(photo, insp.id)
        inspections_payload.append(item)

    # Изменённые фото вне изменённых инспекций (delta) и полный список (bootstrap).
    photo_stmt = (
        select(InspectionPhoto, InspectionChecklist.inspection_id)
        .join(InspectionItemAnswer, InspectionPhoto.answer_id == InspectionItemAnswer.id)
        .join(InspectionChecklist, InspectionItemAnswer.inspection_checklist_id == InspectionChecklist.id)
        .join(Inspection, InspectionChecklist.inspection_id == Inspection.id)
    )
    photo_conditions = []
    scope_condition = await inspection_scope_condition(db, user)
    if scope_condition is not None:
        photo_conditions.append(scope_condition)
    if inspection_id is not None:
        photo_conditions.append(Inspection.id == inspection_id)
    if changed_only and since is not None:
        photo_conditions.append(InspectionPhoto.updated_at >= since)
    if photo_conditions:
        photo_stmt = photo_stmt.where(*photo_conditions)
    photo_rows = await db.execute(photo_stmt)
    for photo, insp_id in photo_rows.unique().all():
        photos_by_id.setdefault(str(photo.id), _photo_payload(photo, insp_id))

    # Справочники. В delta-синхронизации отдаём их целиком (без фильтра по
    # since): они небольшие, а их отсутствие в кэше (например, если доступ
    # пользователю выдали после bootstrap) иначе не восстановить — updated_at
    # самих записей не меняется при изменении scope пользователя.
    enterprises_stmt = select(Enterprise)
    ent_cond = await enterprise_scope_condition(user)
    if ent_cond is not None:
        enterprises_stmt = enterprises_stmt.where(ent_cond)
    enterprises_stmt = enterprises_stmt.order_by(Enterprise.name.asc())
    enterprises = list((await db.execute(enterprises_stmt)).scalars().all())

    orgs_stmt = select(Organization)
    if org_ids is not None:
        if org_ids:
            orgs_stmt = orgs_stmt.where(Organization.id.in_(org_ids))
        else:
            orgs_stmt = orgs_stmt.where(Organization.id.is_(None))
    orgs_stmt = orgs_stmt.order_by(Organization.name.asc())
    organizations = list((await db.execute(orgs_stmt)).scalars().all())

    dept_stmt = select(SubDepartment)
    if ent_ids is not None:
        if ent_ids:
            dept_stmt = dept_stmt.where(SubDepartment.enterprise_id.in_(ent_ids))
        else:
            dept_stmt = dept_stmt.where(SubDepartment.id.is_(None))
    dept_stmt = dept_stmt.order_by(SubDepartment.enterprise_id.asc(), SubDepartment.order_index.asc())
    departments = list((await db.execute(dept_stmt)).scalars().all())

    types_stmt = select(ChecklistType)
    types_stmt = types_stmt.order_by(ChecklistType.order_index.asc(), ChecklistType.name.asc())
    checklist_types = list((await db.execute(types_stmt)).scalars().all())

    safety_rules = list(
        (
            await db.execute(
                select(GlobalSafetyRule).order_by(
                    GlobalSafetyRule.order_index.asc(), GlobalSafetyRule.name.asc()
                )
            )
        ).scalars().all()
    )

    contractors = list(
        (
            await db.execute(
                select(ContractorOrganization)
                .where(ContractorOrganization.is_active == True)
                .order_by(ContractorOrganization.name.asc())
            )
        ).scalars().all()
    )

    payload: Dict[str, Any] = {
        "sync_version": _iso(server_time),
        "server_time": _iso(server_time),
        "organizations": [_organization_payload(o) for o in organizations],
        "enterprises": [_enterprise_payload(e) for e in enterprises],
        "departments": [_department_payload(d) for d in departments],
        "contractors": [_contractor_payload(c) for c in contractors],
        "checklist_types": [_checklist_type_payload(t) for t in checklist_types],
        "templates": [
            _template_to_dict(t, deps_by_template.get(t.id, []))
            for t in templates
        ],
        "inspections": inspections_payload,
        "photos": list(photos_by_id.values()),
        "safety_rules": [
            {
                "id": str(r.id),
                "name": r.name,
                "code": r.code,
                "description": r.description,
                "is_active": r.is_active,
                "order_index": r.order_index,
            }
            for r in safety_rules
        ],
    }
    if include_user:
        payload["user"] = _user_payload(user)

    if changed_only and since is not None:
        tombstones = await _visible_tombstones(db, user, since, inspection_id)
        payload["deleted"] = _deleted_payload(tombstones)
        payload["tombstones"] = [_tombstone_payload(t) for t in tombstones]
    else:
        payload["deleted"] = {
            "templates": [],
            "inspections": [],
            "checklists": [],
            "answers": [],
            "photos": [],
        }
        payload["tombstones"] = []
    return payload


@router.get("/bootstrap")
async def mobile_bootstrap(
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Полный набор данных для автономной работы мобильного приложения."""
    payload = await _build_payload(db, user, include_user=True)
    return JSONResponse(content=payload)


@router.get("/sync")
async def mobile_sync(
    since: Optional[str] = Query(None, description="ISO-время или sync_version последней синхронизации"),
    inspection_id: Optional[str] = Query(None, description="Ограничить синхронизацию одной инспекцией"),
    db: AsyncSession = Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Delta-синхронизация: изменения и удаления сущностей после `since`."""
    since_dt = _parse_since(since)
    inspection_uuid = None
    if inspection_id:
        try:
            inspection_uuid = UUID(inspection_id)
        except (ValueError, TypeError):
            raise HTTPException(status_code=422, detail="Некорректный inspection_id")
        inspection = await db.get(Inspection, inspection_uuid)
        if inspection is None:
            raise HTTPException(status_code=404, detail="Инспекция не найдена")
        await ensure_inspection_access(db, user, inspection)

    payload = await _build_payload(
        db,
        user,
        since=since_dt,
        inspection_id=inspection_uuid,
        include_user=since_dt is None,
    )
    return JSONResponse(content=payload)
