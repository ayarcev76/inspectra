from contextlib import asynccontextmanager
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
import asyncio

from .core.health import router as health_router
from .api.v1.router import router as api_router
from .core.errors import APIError
from .core.token_blacklist import periodic_cleanup
from .services.auth_service import get_biometric_store
from .config import settings


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Startup and shutdown lifecycle for FastAPI."""
    # Startup
    asyncio.create_task(periodic_cleanup(interval_seconds=300))

    async def biometric_cleanup():
        store = get_biometric_store()
        while True:
            await asyncio.sleep(300)
            store.cleanup_expired()

    asyncio.create_task(biometric_cleanup())
    yield
    # Shutdown
    from .core.dependencies import engine
    await engine.dispose()


app = FastAPI(
    title="Inspectra API",
    description="Система инспекций производственной безопасности",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
    lifespan=lifespan,
)


# Глобальная обработка ошибок
@app.exception_handler(APIError)
async def api_error_handler(request: Request, exc: APIError):
    return JSONResponse(
        status_code=exc.http_status,
        content=exc.to_dict(),
    )


@app.exception_handler(Exception)
async def global_error_handler(request: Request, exc: Exception):
    return JSONResponse(
        status_code=500,
        content={
            "error": {
                "code": "INTERNAL_ERROR",
                "message": "Внутренняя ошибка сервера",
                "status": 500,
                "details": str(exc) if app.debug else None,
            }
        },
    )


origins = settings.CORS_ORIGINS if isinstance(settings.CORS_ORIGINS, list) else [origin.strip() for origin in settings.CORS_ORIGINS.split(",") if origin.strip()]

app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(health_router)
app.include_router(api_router)
