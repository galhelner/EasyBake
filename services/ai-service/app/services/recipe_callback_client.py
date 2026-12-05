from typing import Any
import httpx
from app.core.config import get_settings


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
    async with httpx.AsyncClient() as client:
        response = await client.post(
            f"{settings.recipe_service_url}{normalized_path}",
            json=payload,
            headers=headers,
            timeout=timeout,
        )
    response.raise_for_status()
    return response.json()
