import os
from dataclasses import dataclass
from functools import lru_cache


@dataclass(frozen=True)
class Settings:
    gemini_api_key: str
    gemini_model: str
    gemini_fallback_model: str
    gemini_embedding_dim: int
    recipe_service_url: str
    internal_app_secret: str
    host: str
    port: int
    uvicorn_reload: bool
    log_level: str

    def require_internal_app_secret(self) -> str:
        if not self.internal_app_secret:
            raise RuntimeError("INTERNAL_APP_SECRET environment variable is not configured")
        return self.internal_app_secret


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    return Settings(
        gemini_api_key=os.getenv("GEMINI_API_KEY", ""),
        gemini_model=os.getenv("GEMINI_MODEL", "gemini-3.1-flash-lite"),
        gemini_fallback_model=os.getenv("GEMINI_FALLBACK_MODEL", "gemini-3.1-flash-lite"),
        gemini_embedding_dim=int(os.getenv("GEMINI_EMBEDDING_DIM", "768")),
        recipe_service_url=os.getenv("RECIPE_SERVICE_URL", "http://localhost:4000").rstrip("/"),
        internal_app_secret=os.getenv("INTERNAL_APP_SECRET", ""),
        host=os.getenv("HOST", "127.0.0.1"),
        port=int(os.getenv("PORT", "8000")),
        uvicorn_reload=os.getenv("UVICORN_RELOAD", "false").lower() == "true",
        log_level=os.getenv("LOG_LEVEL", "INFO").upper(),
    )
