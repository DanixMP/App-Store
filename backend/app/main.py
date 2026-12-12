"""FastAPI application entry point."""

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.config import get_settings
from app.routers import admin, assets, auth, classroom
from app.routers.health import health_check, router as health_router

settings = get_settings()

app = FastAPI(
    title=settings.app_name,
    version="0.1.0",
)
app.include_router(health_router, prefix=settings.api_prefix)
app.include_router(auth.router, prefix=settings.api_prefix)
app.include_router(assets.router, prefix=settings.api_prefix)
app.include_router(classroom.router, prefix=settings.api_prefix)
app.include_router(admin.router, prefix=settings.api_prefix)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.exception_handler(RequestValidationError)
async def invalid_fields(_request: Request, _error: RequestValidationError):
    # Validation details can otherwise echo submitted passwords or recovery contacts.
    return JSONResponse({"detail": "invalid_fields"}, status_code=422)


@app.middleware("http")
async def private_responses(request: Request, call_next):
    limit = 210 * 1024 * 1024 if request.url.path == f"{settings.api_prefix}/uploads" else 128 * 1024
    content_length = request.headers.get("content-length")
    if content_length and (not content_length.isdigit() or int(content_length) > limit):
        return JSONResponse({"detail": "invalid_attachment"}, status_code=413)
    response = await call_next(request)
    response.headers.setdefault("Cache-Control", "no-store")
    return response


@app.get("/health", include_in_schema=False)
async def compatibility_health() -> dict[str, str]:
    """Keep the plan's original `/health` checkpoint path working."""

    return await health_check()
