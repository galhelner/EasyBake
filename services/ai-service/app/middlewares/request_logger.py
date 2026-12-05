import time
from fastapi import Request
from app.core.logger import get_logger

logger = get_logger()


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
