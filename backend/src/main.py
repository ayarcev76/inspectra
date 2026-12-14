from contextlib import asynccontextmanager
from fastapi import FastAPI, HTTPException, Request
from fastapi.encoders import jsonable_encoder
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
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


# Глобальная обработка ошибок.
# Единый формат: {"error": {"code", "message", "status", "details"}}.

_STATUS_CODES = {
    400: "BAD_REQUEST",
    401: "UNAUTHORIZED",
    403: "FORBIDDEN",
    404: "NOT_FOUND",
    409: "CONFLICT",
    422: "VALIDATION_ERROR",
    429: "RATE_LIMIT_EXCEEDED",
    500: "INTERNAL_ERROR",
    502: "BAD_GATEWAY",
}


def _error_response(status_code: int, code: str, message: str, details=None, headers=None):
    return JSONResponse(
        status_code=status_code,
        content={
            "error": {
                "code": code,
                "message": message,
                "status": status_code,
                "details": details,
            }
        },
        headers=headers,
    )


@app.exception_handler(APIError)
async def api_error_handler(request: Request, exc: APIError):
    return JSONResponse(status_code=exc.http_status, content=exc.to_dict())


@app.exception_handler(HTTPException)
async def http_exception_handler(request: Request, exc: HTTPException):
    detail = exc.detail
    code = _STATUS_CODES.get(exc.status_code, "HTTP_ERROR")
    details = None

    if isinstance(detail, dict):
        if isinstance(detail.get("error"), str):
            code = detail["error"]
        message = detail.get("message") or str(detail)
        details = detail if set(detail) - {"error", "message"} else None
    else:
        message = str(detail)

    return _error_response(exc.status_code, code, message, details, headers=exc.headers)


@app.exception_handler(RequestValidationError)
async def validation_error_handler(request: Request, exc: RequestValidationError):
    return _error_response(
        422,
        "VALIDATION_ERROR",
        "Проверьте корректность переданных данных",
        jsonable_encoder(exc.errors()),
    )


@app.exception_handler(IntegrityError)
async def integrity_error_handler(request: Request, exc: IntegrityError):
    return _error_response(
        409,
        "CONFLICT",
        "Операция нарушает целостность данных: есть связанные записи",
        None,
    )


@app.exception_handler(Exception)
async def global_error_handler(request: Request, exc: Exception):
    return _error_response(
        500,
        "INTERNAL_ERROR",
        "Внутренняя ошибка сервера",
        str(exc) if settings.debug else None,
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
