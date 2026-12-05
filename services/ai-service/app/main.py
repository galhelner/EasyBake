import logging
import os
import sys
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from pathlib import Path

from dotenv import load_dotenv
import uvicorn
from fastapi import FastAPI

# Load environment variables from .env file before any imports that depend on them
load_dotenv()
os.environ.pop("GOOGLE_API_KEY", None)

if __package__ in {None, ""}:
    sys.path.append(str(Path(__file__).resolve().parents[1]))

from app.api.endpoints import router as ai_router  # noqa: E402
from app.core.config import get_settings  # noqa: E402
from app.core.logger import get_logger  # noqa: E402
from app.middlewares.request_logger import log_requests  # noqa: E402

logger = get_logger()
settings = get_settings()


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    # Request logging is handled by the HTTP middleware; disable Uvicorn's duplicate access log.
    logging.getLogger("uvicorn.access").disabled = True
    logger.info(f"EasyBake AI Service model: {settings.gemini_model}")
    logger.info(f"EasyBake AI Service fallback model: {settings.gemini_fallback_model}")
    yield


app = FastAPI(title="EasyBake AI Service", lifespan=lifespan)
app.middleware("http")(log_requests)
app.include_router(ai_router, prefix="/api")


@app.get("/health")
def health_check():
    return {"status": "AI Service is running"}


if __name__ == "__main__":
    uvicorn.run(
        "app.main:app",
        host=settings.host,
        port=settings.port,
        reload=settings.uvicorn_reload,
    )
