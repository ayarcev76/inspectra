from fastapi import APIRouter
from . import auth, users, checklists, inspections, media, platforms, reports, registration, settings

router = APIRouter(prefix="/api/v1")

router.include_router(auth.router, tags=["auth"])
router.include_router(users.router, tags=["users"])
router.include_router(checklists.router, tags=["checklists"])
router.include_router(inspections.router, tags=["inspections"])
router.include_router(media.router, tags=["media"])
router.include_router(platforms.router, tags=["platforms"])
router.include_router(reports.router, tags=["reports"])
router.include_router(registration.router, tags=["registration"])
router.include_router(settings.router, tags=["settings"])
