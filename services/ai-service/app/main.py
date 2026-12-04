import logging
import os
import sys
import time
from contextlib import asynccontextmanager
from collections.abc import AsyncIterator
from pathlib import Path

from dotenv import load_dotenv
import uvicorn
from fastapi import FastAPI, Request

# Load environment variables from .env file before any imports that depend on them
load_dotenv()
os.environ.pop("GOOGLE_API_KEY", None)


if __package__ in {None, ""}:
    sys.path.append(str(Path(__file__).resolve().parents[1]))
    from app.api.endpoints import router as ai_router
    from app.core.logger import get_logger
    from app.services.llm_service import FALLBACK_MODEL_NAME, MODEL_NAME
else:
    from app.api.endpoints import router as ai_router
    from app.core.logger import get_logger
    from app.services.llm_service import FALLBACK_MODEL_NAME, MODEL_NAME

logger = get_logger()


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    # Request logging is handled by the HTTP middleware below; disable Uvicorn's duplicate access log.
    logging.getLogger("uvicorn.access").disabled = True
    logger.info(f"EasyBake AI Service model: {MODEL_NAME}")
    logger.info(f"EasyBake AI Service fallback model: {FALLBACK_MODEL_NAME}")
    yield


app = FastAPI(title="EasyBake AI Service", lifespan=lifespan)


@app.middleware("http")
async def log_requests(request: Request, call_next):
    if request.url.path == "/health":
        return await call_next(request)

    started_at = time.perf_counter()
    status_code = 500
    try:
        response = await call_next(request)
        status_code = response.status_code
        return response
    finally:
        duration_ms = round((time.perf_counter() - started_at) * 1000)
        target = f"{request.url.path}?{request.url.query}" if request.url.query else request.url.path
        message = f"{request.method} {target} {status_code} in {duration_ms}ms"
        if status_code >= 500:
            logger.error(message)
        elif status_code >= 400:
            logger.warning(message)
        else:
            logger.info(message)

app.include_router(ai_router, prefix="/api")

@app.get("/health")
def health_check():
    return {"status": "AI Service is running"}


if __name__ == "__main__":
    uvicorn.run(
        "app.main:app",
        host=os.getenv("HOST", "127.0.0.1"),
        port=int(os.getenv("PORT", "8000")),
        reload=os.getenv("UVICORN_RELOAD", "false").lower() == "true",
    )