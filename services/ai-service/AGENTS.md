# AI Service (`services/ai-service`) — Agent Instructions

`ai-service` (port `8000`) is EasyBake's Python FastAPI microservice powering Chef Pierre's multi-agent system (**Google ADK**) and direct LLM utilities (**Google GenAI SDK**).

---

## 1. Architecture & Non-Obvious Gotchas

- **Configuration & API Key (`app/core/config.py`, `app/main.py`)**:
  - All environment settings are centralized in `get_settings()` (`app/core/config.py`).
  - `app/main.py` calls `os.environ.pop("GOOGLE_API_KEY", None)` immediately after `load_dotenv()` so `google-genai` and `google-adk` consistently use `GEMINI_API_KEY` without key conflicts.
  - Callback requests to `recipe-service` go through `post_recipe_internal()` (`app/services/recipe_callback_client.py`), which requires `INTERNAL_APP_SECRET` (`require_internal_app_secret()`).
- **Google GenAI Client (`app/services/llm_service.py`)**:
  - Use `get_genai_client()` (lazy `@lru_cache`) rather than instantiating `genai.Client` at import time.
  - Because `client.models.generate_content` and `client.models.embed_content` are synchronous, always wrap them in `await asyncio.to_thread(...)` when calling from `async def` functions or ADK tools.
- **ADK ContextVars & SSE Streaming (`app/agents/tools.py`, `app/utils/helpers.py`)**:
  - `auth_token_var`, `recipe_id_var`, and `stream_queue_var` are `contextvars.ContextVar` instances initialized per request in `AgentService.chat_stream()`.
  - To emit a structured UI card (`recipeCreated`, `searchResults`, `shoppingListAdded`) from an ADK tool, push `{"type": "<eventType>", ...}` onto `stream_queue_var.get()`.
  - `stream_agent_sse_events()` (`app/utils/helpers.py`) intercepts the `---METADATA---` delimiter emitted by `kitchen_assistant_agent` and converts it into a `{"type": "metadata", ...}` SSE frame.

---

## 2. Verification Commands

Run from `services/ai-service` using the local virtual environment (`.\venv\Scripts\`):

- **Unit tests**: `.\venv\Scripts\pytest.exe` (on Windows, run with `BypassSandbox: true` because `asyncio` `ProactorEventLoop` stalls in the sandbox)
- **Linter**: `.\venv\Scripts\ruff.exe check`
- **Syntax check**: `.\venv\Scripts\python.exe -m py_compile app/main.py app/api/endpoints.py app/services/agent_service.py app/services/llm_service.py app/agents/tools.py`
- **Local dev server**: `.\venv\Scripts\uvicorn.exe app.main:app --host 0.0.0.0 --port 8000 --reload`
