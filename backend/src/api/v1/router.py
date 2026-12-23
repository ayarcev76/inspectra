from fastapi import APIRouter, Depends
from sqlalchemy import select
from ...core.dependencies import get_db
from ...models.inspection import Enterprise
from ...api.deps import get_current_user_full, enterprise_scope_condition
from . import auth, users, checklists, inspections, media, reports, registration, settings, organizations, checklist_types, mobile, contractors, notifications, push, inbox

router = APIRouter(prefix="/api/v1")

router.include_router(auth.router, tags=["auth"])
router.include_router(users.router, tags=["users"])
router.include_router(checklists.router, tags=["checklists"])
router.include_router(checklist_types.router, tags=["checklist-types"])
router.include_router(inspections.router, tags=["inspections"])
router.include_router(media.router, tags=["media"])
router.include_router(reports.router, tags=["reports"])
router.include_router(registration.router, tags=["registration"])
router.include_router(settings.router, tags=["settings"])
router.include_router(organizations.router, tags=["organizations"])
router.include_router(mobile.router, tags=["mobile"])
router.include_router(contractors.router, tags=["contractors"])
router.include_router(notifications.router, tags=["notifications"])
router.include_router(inbox.router, tags=["notifications"])
router.include_router(push.router, tags=["push"])


# ── Global enterprises alias: GET /enterprises/ ─────────────────────

@router.get("/enterprises/", tags=["enterprises"])
async def list_all_enterprises_alias(
    active_only: bool = True,
    db=Depends(get_db),
    user=Depends(get_current_user_full),
):
    """Список предприятий, доступных пользователю по scope."""
    stmt = select(Enterprise)
    scope_condition = await enterprise_scope_condition(user)
    if scope_condition is not None:
        stmt = stmt.where(scope_condition)
    if active_only:
        stmt = stmt.where(Enterprise.is_active == True)
    stmt = stmt.order_by(Enterprise.name)
    result = await db.execute(stmt)
    enterprises = result.scalars().all()
    return [
        {
            "id": str(e.id),
            "name": e.name,
            "address": e.address,
            "is_active": e.is_active,
            "organization_id": str(e.organization_id) if e.organization_id else None,
        }
        for e in enterprises
    ]
