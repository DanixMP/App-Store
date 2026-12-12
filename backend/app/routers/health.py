"""Health-check routes."""

from fastapi import APIRouter

router = APIRouter(tags=["health"])


async def health_check() -> dict[str, str]:
    """Return a minimal payload confirming that the API process is alive."""

    return {"status": "ok"}


@router.get("/health", summary="Check API health")
async def read_health() -> dict[str, str]:
    return await health_check()
