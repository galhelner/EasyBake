from typing import Any
import httpx
from app.core.config import get_settings
from app.core.logger import get_logger

logger = get_logger()


async def post_recipe_internal(
    path: str,
    payload: dict[str, Any],
    auth_token: str | None = None,
    timeout: float = 30.0,
) -> Any:
    settings = get_settings()
    headers = {"X-App-Secret": settings.require_internal_app_secret()}
    if auth_token:
        headers["Authorization"] = auth_token

    normalized_path = path if path.startswith("/") else f"/{path}"
    logger.debug(f"Calling recipe-service internal endpoint: POST {normalized_path}")
    try:
        async with httpx.AsyncClient() as client:
            response = await client.post(
                f"{settings.recipe_service_url}{normalized_path}",
                json=payload,
                headers=headers,
                timeout=timeout,
            )
        response.raise_for_status()
        return response.json()
    except httpx.HTTPStatusError as exc:
        logger.error(
            f"Recipe-service callback failed: POST {normalized_path} status={exc.response.status_code}"
        )
        raise
    except httpx.RequestError as exc:
        logger.error(f"Recipe-service callback request error: POST {normalized_path} error={exc}")
        raise
