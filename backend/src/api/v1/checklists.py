from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func, delete, update
from typing import List, Optional
from uuid import UUID

from ...core.dependencies import get_db
from ...api.deps import get_current_user, require_roles
from ...models.checklist import (
    Checklist, ChecklistSection, ChecklistItem,
    ChecklistNormativeRef, ChecklistItemFlags, ChecklistItemTimeEstimate,
    ChecklistItemDependency, GlobalSafetyRule,
)
from ...models.inspection import InspectionChecklist, InspectionItemAnswer
from ...services.tombstone_service import add_tombstone
from ...services.checklist_dependencies import (
    DependencyValidationError,
    validate_dependencies,
)
from ...schemas.checklist import (
    ChecklistCreate, ChecklistUpdate, ChecklistOut, ChecklistListResponse,
    ChecklistSectionCreate, ChecklistSectionOut, ChecklistItemCreate,
    ChecklistItemOut, NormativeRefOut, ItemFlagsOut, TimeEstimateOut,
    NormativeRefCreate, ItemFlagsCreate, TimeEstimateCreate,
    GlobalSafetyRuleCreate, GlobalSafetyRuleUpdate, GlobalSafetyRuleOut,
    GlobalSafetyRuleListResponse,
    ChecklistUpdateFull,
)

router = APIRouter(prefix="/checklists")


async def _load_dependencies_by_checklist(
    db: AsyncSession, checklist_ids: List[UUID]
) -> dict:
    """Загрузить зависимости пунктов для набора шаблонов."""
    if not checklist_ids:
        return {}
    result_rows = await db.execute(
        select(ChecklistItemDependency)
        .where(ChecklistItemDependency.checklist_id.in_(checklist_ids))
        .order_by(ChecklistItemDependency.created_at)
    )
    by_checklist: dict = {}
    for row in result_rows.scalars().all():
        by_checklist.setdefault(row.checklist_id, []).append({
            "id": str(row.id),
            "checklist_id": str(row.checklist_id),
            "trigger_item_id": str(row.trigger_item_id),
            "dependent_item_id": str(row.dependent_item_id),
            "trigger_status": row.trigger_status,
            "auto_status": row.auto_status,
            "auto_na_subtype": row.auto_na_subtype,
        })
    return by_checklist


def _resolve_dependencies(
    raw_dependencies, client_to_item: dict
) -> list:
    """Сопоставить client_item_id из payload с созданными пунктами и проверить."""
    if not raw_dependencies:
        return []
    resolved = []
    for dep in raw_dependencies:
        trigger = client_to_item.get(dep.trigger_client_item_id)
        dependent = client_to_item.get(dep.dependent_client_item_id)
        if trigger is None or dependent is None:
            raise HTTPException(
                status_code=422,
                detail="Зависимость ссылается на несуществующий пункт",
            )
        resolved.append({
            "trigger_item_id": trigger,
            "dependent_item_id": dependent,
            "trigger_status": dep.trigger_status or "fail",
            "auto_status": dep.auto_status,
            "auto_na_subtype": dep.auto_na_subtype,
        })
    try:
        validate_dependencies(resolved)
    except DependencyValidationError as exc:
        raise HTTPException(status_code=422, detail=str(exc))
    return resolved


async def _create_dependency_rows(
    db: AsyncSession,
    checklist_id: UUID,
    raw_dependencies,
    client_to_item: dict,
) -> None:
    for dep in _resolve_dependencies(raw_dependencies, client_to_item):
        db.add(ChecklistItemDependency(
            checklist_id=checklist_id,
            trigger_item_id=dep["trigger_item_id"],
            dependent_item_id=dep["dependent_item_id"],
            trigger_status=dep["trigger_status"],
            auto_status=dep["auto_status"],
            auto_na_subtype=dep["auto_na_subtype"],
        ))


async def _load_full_checklist(db: AsyncSession, checklist_id: UUID) -> dict:
    """Load checklist with all nested data (no setattr on relationships)."""
    stmt = select(Checklist).where(Checklist.id == checklist_id)
    result = await db.execute(stmt)
    checklist = result.scalar_one_or_none()
    if not checklist:
        return None

    # Load sections
    stmt = select(ChecklistSection).where(
        ChecklistSection.checklist_id == checklist_id
    ).order_by(ChecklistSection.order_index)
    result = await db.execute(stmt)
    sections = result.scalars().all()

    # Build section dicts with nested items
    section_dicts = []
    for sec in sections:
        # Load items for this section
        stmt = select(ChecklistItem).where(
            ChecklistItem.section_id == sec.id
        ).order_by(ChecklistItem.order_index)
        result = await db.execute(stmt)
        items = result.scalars().all()

        item_dicts = []
        for item in items:
            # Normative refs
            stmt = select(ChecklistNormativeRef).where(
                ChecklistNormativeRef.item_id == item.id
            )
            result = await db.execute(stmt)
            refs = result.scalars().all()
            ref_list = [
                {
                    "id": str(r.id),
                    "item_id": str(r.item_id),
                    "normative_doc": r.normative_doc,
                    "normative_clause": r.normative_clause,
                    "normative_text": r.normative_text,
                }
                for r in refs
            ]

            # Flags
            stmt = select(ChecklistItemFlags).where(
                ChecklistItemFlags.item_id == item.id
            )
            result = await db.execute(stmt)
            flags = result.scalar_one_or_none()
            flags_dict = {
                "id": str(flags.id),
                "item_id": str(flags.item_id),
                "stop_work": flags.stop_work,
                "gross_violation": flags.gross_violation,
                "safety_rule_id": str(flags.safety_rule_id) if flags.safety_rule_id else None,
                "photo_required_yes": flags.photo_required_yes,
                "photo_required_no": flags.photo_required_no,
                "allow_na": flags.allow_na,
            } if flags else None

            # Time estimate
            stmt = select(ChecklistItemTimeEstimate).where(
                ChecklistItemTimeEstimate.item_id == item.id
            )
            result = await db.execute(stmt)
            te = result.scalar_one_or_none()
            te_dict = {
                "id": str(te.id),
                "item_id": str(te.item_id),
                "estimated_seconds": te.estimated_seconds,
                "weight": te.weight,
            } if te else None

            item_dicts.append({
                "id": str(item.id),
                "section_id": str(item.section_id),
                "question": item.question,
                "order_index": item.order_index,
                "category": item.category,
                "normative_refs": ref_list,
                "flags": flags_dict,
                "time_estimate": te_dict,
            })

        section_dicts.append({
            "id": str(sec.id),
            "checklist_id": str(sec.checklist_id),
            "name": sec.name,
            "order_index": sec.order_index,
            "description": sec.description,
            "items": item_dicts,
        })

    deps_by_checklist = await _load_dependencies_by_checklist(db, [checklist_id])

    return {
        "id": str(checklist.id),
        "name": checklist.name,
        "type": checklist.type_code,
        "version": checklist.version,
        "is_active": checklist.is_active,
        "enterprise_id": str(checklist.enterprise_id) if checklist.enterprise_id else None,
        "created_at": checklist.created_at,
        "updated_at": checklist.updated_at,
        "sections": section_dicts,
        "dependencies": deps_by_checklist.get(checklist_id, []),
    }


# === Глобальные правила безопасности ===

@router.get("/safety-rules", response_model=GlobalSafetyRuleListResponse)
@router.get("/safety-rules/", response_model=GlobalSafetyRuleListResponse)
async def list_safety_rules(
    skip: int = 0,
    limit: int = 100,
    is_active: Optional[bool] = None,
    db: AsyncSession = Depends(get_db),
    user: any = Depends(get_current_user),
):
    stmt = select(GlobalSafetyRule).order_by(GlobalSafetyRule.order_index, GlobalSafetyRule.name)
    count_stmt = select(func.count()).select_from(GlobalSafetyRule)

    if is_active is not None:
        stmt = stmt.where(GlobalSafetyRule.is_active == is_active)
        count_stmt = count_stmt.where(GlobalSafetyRule.is_active == is_active)

    count_result = await db.execute(count_stmt)
    total = count_result.scalar_one()

    stmt = stmt.offset(skip).limit(limit)
    result = await db.execute(stmt)
    rules = result.scalars().all()

    return {"total": total, "skip": skip, "limit": limit, "items": list(rules)}


@router.get("/safety-rules/{rule_id}", response_model=GlobalSafetyRuleOut)
async def get_safety_rule(
    rule_id: str,
    db: AsyncSession = Depends(get_db),
    user: any = Depends(get_current_user),
):
    rule = await db.get(GlobalSafetyRule, UUID(rule_id))
    if not rule:
        raise HTTPException(status_code=404, detail="Правило безопасности не найдено")
    return rule


@router.post("/safety-rules", response_model=GlobalSafetyRuleOut, status_code=201)
async def create_safety_rule(
    body: GlobalSafetyRuleCreate,
    db: AsyncSession = Depends(get_db),
    user=Depends(require_roles("admin")),
):
    result = await db.execute(
        select(GlobalSafetyRule).where(GlobalSafetyRule.code == body.code)
    )
    if result.scalar_one_or_none():
        raise HTTPException(status_code=400, detail="Правило с таким кодом уже существует")

    rule = GlobalSafetyRule(
        name=body.name,
        code=body.code,
        description=body.description,
        is_active=body.is_active,
        order_index=body.order_index,
    )
    db.add(rule)
    await db.flush()
    await db.refresh(rule)
    return rule


@router.put("/safety-rules/{rule_id}", response_model=GlobalSafetyRuleOut)
async def update_safety_rule(
    rule_id: str,
    body: GlobalSafetyRuleUpdate,
    db: AsyncSession = Depends(get_db),
    user=Depends(require_roles("admin")),
):
    rule = await db.get(GlobalSafetyRule, UUID(rule_id))
    if not rule:
        raise HTTPException(status_code=404, detail="Правило безопасности не найдено")

    if body.code:
        result = await db.execute(
            select(GlobalSafetyRule)
            .where(GlobalSafetyRule.code == body.code, GlobalSafetyRule.id != UUID(rule_id))
        )
        if result.scalar_one_or_none():
            raise HTTPException(status_code=400, detail="Правило с таким кодом уже существует")

    for field, value in body.model_dump(exclude_none=True).items():
        setattr(rule, field, value)

    await db.flush()
    await db.refresh(rule)
    return rule


@router.delete("/safety-rules/{rule_id}", status_code=204)
async def delete_safety_rule(
    rule_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(require_roles("admin")),
):
    rule = await db.get(GlobalSafetyRule, UUID(rule_id))
    if not rule:
        raise HTTPException(status_code=404, detail="Правило безопасности не найдено")
    await db.delete(rule)


# === Список чек-листов ===

@router.get("/", response_model=dict)
async def list_checklists(
    skip: int = 0,
    limit: int = 100,
    is_active: Optional[bool] = None,
    db: AsyncSession = Depends(get_db),
    user: any = Depends(get_current_user),
):
    from sqlalchemy.orm import selectinload

    count_stmt = select(func.count()).select_from(Checklist)

    if is_active is not None:
        count_stmt = count_stmt.where(Checklist.is_active == is_active)

    count_result = await db.execute(count_stmt)
    total = count_result.scalar_one()

    # Eager-load all nested relationships with selectinload (no lazy-load, no greenlet)
    stmt = select(Checklist)
    if is_active is not None:
        stmt = stmt.where(Checklist.is_active == is_active)
    stmt = stmt.options(
        selectinload(Checklist.sections).selectinload(ChecklistSection.items)
            .selectinload(ChecklistItem.normative_refs),
        selectinload(Checklist.sections).selectinload(ChecklistSection.items)
            .selectinload(ChecklistItem.flags),
        selectinload(Checklist.sections).selectinload(ChecklistSection.items)
            .selectinload(ChecklistItem.time_estimate),
    )
    stmt = stmt.offset(skip).limit(limit).order_by(Checklist.name)
    result = await db.execute(stmt)
    checklists = result.scalars().all()

    deps_by_checklist = await _load_dependencies_by_checklist(
        db, [cl.id for cl in checklists]
    )

    # Map ORM objects to dicts (selectinload ensures relationships are already loaded)
    items = []
    for cl in checklists:
        sections = []
        for sec in cl.sections:
            items_list = []
            for it in sec.items:
                norm_refs = [
                    {
                        "id": str(r.id), "item_id": str(r.item_id),
                        "normative_doc": r.normative_doc,
                        "normative_clause": r.normative_clause,
                        "normative_text": r.normative_text,
                    }
                    for r in it.normative_refs
                ]
                flags_dict = None
                if it.flags:
                    flags_dict = {
                        "id": str(it.flags.id), "item_id": str(it.flags.item_id),
                        "stop_work": it.flags.stop_work,
                        "gross_violation": it.flags.gross_violation,
                        "safety_rule_id": str(it.flags.safety_rule_id) if it.flags.safety_rule_id else None,
                        "photo_required_yes": it.flags.photo_required_yes,
                        "photo_required_no": it.flags.photo_required_no,
                        "allow_na": it.flags.allow_na,
                    }
                te_dict = None
                if it.time_estimate:
                    te_dict = {
                        "id": str(it.time_estimate.id),
                        "item_id": str(it.time_estimate.item_id),
                        "estimated_seconds": it.time_estimate.estimated_seconds,
                        "weight": it.time_estimate.weight,
                    }
                items_list.append({
                    "id": str(it.id), "section_id": str(it.section_id),
                    "question": it.question, "order_index": it.order_index,
                    "category": it.category,
                    "normative_refs": norm_refs,
                    "flags": flags_dict,
                    "time_estimate": te_dict,
                })
            sections.append({
                "id": str(sec.id), "checklist_id": str(sec.checklist_id),
                "name": sec.name, "order_index": sec.order_index,
                "description": sec.description,
                "items": items_list,
            })
        items.append({
            "id": str(cl.id), "name": cl.name, "type": cl.type_code,
            "version": cl.version, "is_active": cl.is_active,
            "enterprise_id": str(cl.enterprise_id) if cl.enterprise_id else None,
            "created_at": cl.created_at, "updated_at": cl.updated_at,
            "sections": sections,
            "dependencies": deps_by_checklist.get(cl.id, []),
        })

    return {"total": total, "skip": skip, "limit": limit, "items": items}


@router.get("/{checklist_id}", response_model=dict)
async def get_checklist(
    checklist_id: str,
    db: AsyncSession = Depends(get_db),
    user: any = Depends(get_current_user),
):
    result = await _load_full_checklist(db, UUID(checklist_id))
    if not result:
        raise HTTPException(status_code=404, detail="Шаблон чек-листа не найден")
    return result


@router.post("/", response_model=dict, status_code=201)
async def create_checklist(
    body: ChecklistCreate,
    db: AsyncSession = Depends(get_db),
    user=Depends(require_roles("admin")),
):
    checklist = Checklist(
        name=body.name,
        type_code=body.type,
        enterprise_id=UUID(body.enterprise_id) if body.enterprise_id else None,
    )
    db.add(checklist)
    await db.flush()

    client_to_item: dict = {}
    if hasattr(body, "sections"):
        for section_data in getattr(body, "sections", []):
            section = ChecklistSection(
                checklist_id=checklist.id,
                name=section_data.name,
                order_index=section_data.order_index,
                description=section_data.description,
            )
            db.add(section)
            await db.flush()

            for item_data in getattr(section_data, "items", []):
                item = ChecklistItem(
                    section_id=section.id,
                    question=item_data.question,
                    order_index=item_data.order_index,
                    category=item_data.category,
                )
                db.add(item)
                await db.flush()
                if item_data.client_item_id:
                    if item_data.client_item_id in client_to_item:
                        raise HTTPException(
                            status_code=422,
                            detail="Дублирующийся client_item_id пункта",
                        )
                    client_to_item[item_data.client_item_id] = item.id

                if item_data.normative_refs:
                    for ref_data in item_data.normative_refs:
                        ref = ChecklistNormativeRef(
                            item_id=item.id,
                            normative_doc=ref_data.normative_doc,
                            normative_clause=ref_data.normative_clause,
                            normative_text=ref_data.normative_text,
                        )
                        db.add(ref)

                if item_data.flags:
                    flags = ChecklistItemFlags(
                        item_id=item.id,
                        stop_work=item_data.flags.stop_work,
                        gross_violation=item_data.flags.gross_violation,
                        safety_rule_id=item_data.flags.safety_rule_id,
                        photo_required_yes=item_data.flags.photo_required_yes,
                        photo_required_no=item_data.flags.photo_required_no,
                        allow_na=item_data.flags.allow_na,
                    )
                    db.add(flags)

                if item_data.time_estimate:
                    te = ChecklistItemTimeEstimate(
                        item_id=item.id,
                        estimated_seconds=item_data.time_estimate.estimated_seconds,
                        weight=item_data.time_estimate.weight,
                    )
                    db.add(te)

    await _create_dependency_rows(
        db,
        checklist.id,
        getattr(body, "dependencies", None) or [],
        client_to_item,
    )

    await db.flush()
    await db.refresh(checklist)
    return await _load_full_checklist(db, checklist.id)


@router.post("/{checklist_id}/activate", response_model=dict)
async def activate_checklist(
    checklist_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(require_roles("admin")),
):
    checklist = await db.get(Checklist, UUID(checklist_id))
    if not checklist:
        raise HTTPException(status_code=404, detail="Шаблон чек-листа не найден")

    # Активной может быть только одна версия шаблона данного типа.
    await db.execute(
        update(Checklist)
        .where(
            Checklist.type_code == checklist.type_code,
            Checklist.id != checklist.id,
            Checklist.is_active == True,
        )
        .values(is_active=False)
    )
    checklist.is_active = True
    await db.flush()
    await db.refresh(checklist)
    return await _load_full_checklist(db, checklist.id)


@router.put("/{checklist_id}", response_model=dict)
async def update_checklist(
    checklist_id: str,
    body: ChecklistUpdateFull,
    db: AsyncSession = Depends(get_db),
    user=Depends(require_roles("admin")),
):
    checklist = await db.get(Checklist, UUID(checklist_id))
    if not checklist:
        raise HTTPException(status_code=404, detail="Шаблон чек-листа не найден")

    # Неизменяемые версии: правка создаёт новую версию, а старая остаётся
    # доступной для уже созданных инспекций. Редактировать можно и неактивную
    # версию — например, чтобы вернуть её в работу.
    type_code = body.type_code or checklist.type_code
    max_version = await db.scalar(
        select(func.max(Checklist.version)).where(Checklist.type_code == type_code)
    )
    new_checklist = Checklist(
        name=body.name if body.name is not None else checklist.name,
        type_code=type_code,
        version=(max_version or checklist.version) + 1,
        is_active=True if body.is_active is None else body.is_active,
        enterprise_id=(
            UUID(body.enterprise_id) if body.enterprise_id is not None else checklist.enterprise_id
        ),
        organization_id=checklist.organization_id,
    )
    db.add(new_checklist)
    await db.flush()

    checklist.is_active = False
    if new_checklist.is_active:
        # Активной может быть только одна версия шаблона данного типа.
        await db.execute(
            update(Checklist)
            .where(
                Checklist.type_code == type_code,
                Checklist.id != new_checklist.id,
                Checklist.is_active == True,
            )
            .values(is_active=False)
        )
    await db.flush()

    # Create new sections/items
    client_to_item: dict = {}
    if body.sections:
        for section_data in body.sections:
            section = ChecklistSection(
                checklist_id=new_checklist.id,
                name=section_data.name,
                order_index=section_data.order_index,
                description=section_data.description,
            )
            db.add(section)
            await db.flush()

            for item_data in section_data.items:
                item = ChecklistItem(
                    section_id=section.id,
                    question=item_data.question or "",
                    order_index=item_data.order_index if item_data.order_index is not None else 0,
                    category=item_data.category,
                )
                db.add(item)
                await db.flush()
                if item_data.client_item_id:
                    if item_data.client_item_id in client_to_item:
                        raise HTTPException(
                            status_code=422,
                            detail="Дублирующийся client_item_id пункта",
                        )
                    client_to_item[item_data.client_item_id] = item.id

                if item_data.normative_refs:
                    for ref_data in item_data.normative_refs:
                        ref = ChecklistNormativeRef(
                            item_id=item.id,
                            normative_doc=ref_data.normative_doc,
                            normative_clause=ref_data.normative_clause,
                            normative_text=ref_data.normative_text,
                        )
                        db.add(ref)

                if item_data.flags:
                    flags = ChecklistItemFlags(
                        item_id=item.id,
                        stop_work=item_data.flags.stop_work,
                        gross_violation=item_data.flags.gross_violation,
                        safety_rule_id=item_data.flags.safety_rule_id,
                        photo_required_yes=item_data.flags.photo_required_yes,
                        photo_required_no=item_data.flags.photo_required_no,
                        allow_na=item_data.flags.allow_na,
                    )
                    db.add(flags)

                if item_data.time_estimate:
                    te = ChecklistItemTimeEstimate(
                        item_id=item.id,
                        estimated_seconds=item_data.time_estimate.estimated_seconds,
                        weight=item_data.time_estimate.weight,
                    )
                    db.add(te)

    await _create_dependency_rows(
        db,
        new_checklist.id,
        body.dependencies or [],
        client_to_item,
    )

    await db.flush()
    await db.refresh(new_checklist)
    return await _load_full_checklist(db, new_checklist.id)


@router.delete("/{checklist_id}", status_code=204)
async def delete_checklist(
    checklist_id: str,
    db: AsyncSession = Depends(get_db),
    user=Depends(require_roles("admin")),
):
    checklist = await db.get(Checklist, UUID(checklist_id))
    if not checklist:
        raise HTTPException(status_code=404, detail="Шаблон чек-листа не найден")

    used_by_inspections = await db.scalar(
        select(func.count())
        .select_from(InspectionChecklist)
        .where(InspectionChecklist.checklist_id == checklist.id)
    )
    if used_by_inspections:
        raise HTTPException(
            status_code=409,
            detail="Нельзя удалить шаблон: на эту версию ссылаются инспекции",
        )

    used_answers = await db.scalar(
        select(func.count())
        .select_from(InspectionItemAnswer)
        .join(ChecklistItem, ChecklistItem.id == InspectionItemAnswer.checklist_item_id)
        .join(ChecklistSection, ChecklistSection.id == ChecklistItem.section_id)
        .where(ChecklistSection.checklist_id == checklist.id)
    )
    if used_answers:
        raise HTTPException(
            status_code=409,
            detail="Нельзя удалить шаблон: по его пунктам уже есть ответы в инспекциях",
        )

    await add_tombstone(db, "template", str(checklist.id))
    await db.delete(checklist)
    await db.flush()


@router.post("/{checklist_id}/sections", response_model=dict, status_code=201)
async def create_section(
    checklist_id: str,
    body: ChecklistSectionCreate,
    db: AsyncSession = Depends(get_db),
    user=Depends(require_roles("admin")),
):
    checklist = await db.get(Checklist, UUID(checklist_id))
    if not checklist:
        raise HTTPException(status_code=404, detail="Шаблон чек-листа не найден")

    section = ChecklistSection(
        checklist_id=UUID(checklist_id),
        name=body.name,
        order_index=body.order_index,
        description=body.description,
    )
    db.add(section)
    await db.flush()
    await db.refresh(section)
    return {
        "id": str(section.id),
        "checklist_id": str(section.checklist_id),
        "name": section.name,
        "order_index": section.order_index,
        "description": section.description,
        "items": [],
    }


@router.post("/sections/{section_id}/items", response_model=dict, status_code=201)
async def create_item(
    section_id: str,
    body: ChecklistItemCreate,
    db: AsyncSession = Depends(get_db),
    user=Depends(require_roles("admin")),
):
    section = await db.get(ChecklistSection, UUID(section_id))
    if not section:
        raise HTTPException(status_code=404, detail="Раздел не найден")

    item = ChecklistItem(
        section_id=UUID(section_id),
        question=body.question,
        order_index=body.order_index,
        category=body.category,
    )
    db.add(item)
    await db.flush()
    await db.refresh(item)

    if body.normative_refs:
        for ref_data in body.normative_refs:
            ref = ChecklistNormativeRef(
                item_id=item.id,
                normative_doc=ref_data.normative_doc,
                normative_clause=ref_data.normative_clause,
                normative_text=ref_data.normative_text,
            )
            db.add(ref)

    if body.flags:
        flags = ChecklistItemFlags(
            item_id=item.id,
            stop_work=body.flags.stop_work,
            gross_violation=body.flags.gross_violation,
            safety_rule_id=body.flags.safety_rule_id,
            photo_required_yes=body.flags.photo_required_yes,
            photo_required_no=body.flags.photo_required_no,
            allow_na=body.flags.allow_na,
        )
        db.add(flags)

    if body.time_estimate:
        te = ChecklistItemTimeEstimate(
            item_id=item.id,
            estimated_seconds=body.time_estimate.estimated_seconds,
            weight=body.time_estimate.weight,
        )
        db.add(te)

    await db.flush()
    await db.refresh(item)

    # Retrieve created related objects (don't use getattr on relationship in async context)
    ref_list = []
    if body.normative_refs:
        for ref_data in body.normative_refs:
            ref = await db.execute(
                select(ChecklistNormativeRef).where(
                    ChecklistNormativeRef.item_id == item.id,
                    ChecklistNormativeRef.normative_doc == ref_data.normative_doc,
                )
            )
            r = ref.scalar_one_or_none()
            if r:
                ref_list.append({
                    "id": str(r.id),
                    "item_id": str(r.item_id),
                    "normative_doc": r.normative_doc,
                    "normative_clause": r.normative_clause,
                    "normative_text": r.normative_text,
                })

    flags_dict = None
    if body.flags:
        f = await db.execute(
            select(ChecklistItemFlags).where(ChecklistItemFlags.item_id == item.id)
        )
        flags = f.scalar_one_or_none()
        if flags:
            flags_dict = {
                "id": str(flags.id),
                "item_id": str(flags.item_id),
                "stop_work": flags.stop_work,
                "gross_violation": flags.gross_violation,
                "safety_rule_id": str(flags.safety_rule_id) if flags.safety_rule_id else None,
                "photo_required_yes": flags.photo_required_yes,
                "photo_required_no": flags.photo_required_no,
                "allow_na": flags.allow_na,
            }

    te_dict = None
    if body.time_estimate:
        te = await db.execute(
            select(ChecklistItemTimeEstimate).where(ChecklistItemTimeEstimate.item_id == item.id)
        )
        t = te.scalar_one_or_none()
        if t:
            te_dict = {
                "id": str(t.id),
                "item_id": str(t.item_id),
                "estimated_seconds": t.estimated_seconds,
                "weight": t.weight,
            }

    return {
        "id": str(item.id),
        "section_id": str(item.section_id),
        "question": item.question,
        "order_index": item.order_index,
        "category": item.category,
        "normative_refs": ref_list,
        "flags": flags_dict,
        "time_estimate": te_dict,
    }
