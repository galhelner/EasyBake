import asyncio
import time
from typing import Optional, AsyncIterator, Any
from google.genai import types
from google.adk import Event
from google.adk.agents.callback_context import CallbackContext
from google.adk.models.google_llm import Gemini
from google.adk.models.llm_request import LlmRequest
from google.adk.models.llm_response import LlmResponse
from google.adk.apps import App
from google.adk.plugins import BasePlugin
from google.adk.runners import Runner
from google.adk.sessions import InMemorySessionService
from app.agents.root_router.agent import get_root_router_agent
from app.agents.tools import auth_token_var, stream_queue_var, recipe_id_var
from app.core.config import get_settings
from app.core.logger import get_logger
from app.services.llm_service import (
    format_error_summary,
    get_effective_model,
    is_fallback_worthy_error,
    mark_model_unavailable,
)

logger = get_logger()
FALLBACK_MODEL_NAME = get_settings().gemini_fallback_model
STREAM_KEEPALIVE_INTERVAL_SECONDS = 10.0


class ModelFallbackPlugin(BasePlugin):
    """Falls back to a secondary Gemini model on transient 503/429 model errors."""

    def __init__(self, fallback_model: str = FALLBACK_MODEL_NAME):
        super().__init__(name="model_fallback_plugin")
        self.fallback_model = fallback_model

    async def before_model_callback(
        self,
        *,
        callback_context: CallbackContext,
        llm_request: LlmRequest,
    ) -> Optional[LlmResponse]:
        if not self.fallback_model or not llm_request.model:
            return None

        effective_model = get_effective_model(llm_request.model, self.fallback_model)
        if effective_model != llm_request.model:
            logger.info(
                f"Using sticky fallback model '{effective_model}' instead of '{llm_request.model}'."
            )
            llm_request.model = effective_model
        return None

    async def on_model_error_callback(
        self,
        *,
        callback_context: CallbackContext,
        llm_request: LlmRequest,
        error: Exception,
    ) -> Optional[LlmResponse]:
        if (
            not self.fallback_model
            or llm_request.model == self.fallback_model
            or not is_fallback_worthy_error(error)
        ):
            return None

        if llm_request.model:
            mark_model_unavailable(llm_request.model)
        logger.warning(
            f"ADK model '{llm_request.model}' failed ({format_error_summary(error)}); "
            f"falling back to '{self.fallback_model}'."
        )
        fallback_request = llm_request.model_copy(update={"model": self.fallback_model})
        fallback_llm = Gemini(model=self.fallback_model)
        async for response in fallback_llm.generate_content_async(fallback_request, stream=False):
            return response
        return None


def _short_session(session_id: str) -> str:
    if len(session_id) <= 12:
        return session_id
    return session_id[-8:]


def _format_tool_arg_keys(args: Any) -> str:
    if isinstance(args, dict) and args:
        return ", ".join(sorted(str(k) for k in args.keys()))
    return ""


class AgentService:
    def __init__(self):
        # InMemory session store and runner
        self.sessions = InMemorySessionService()
        plugins = [ModelFallbackPlugin(FALLBACK_MODEL_NAME)] if FALLBACK_MODEL_NAME else []
        adk_app = App(
            name="EasyBake",
            root_agent=get_root_router_agent(),
            plugins=plugins,
        )
        self.runner = Runner(
            app=adk_app,
            session_service=self.sessions,
        )

    async def chat_stream(
        self,
        prompt: str,
        page_context: str,
        session_id: str,
        recipe_context: Optional[str] = None,
        recipe_id: Optional[str] = None,
        authorization: Optional[str] = None,
        history: Optional[list[Any]] = None,
    ) -> AsyncIterator[dict | str]:
        # 1. Setup Request Context variables
        auth_token_var.set(authorization)
        recipe_id_var.set(recipe_id)

        # 2. Setup the stream queue
        queue = asyncio.Queue()
        stream_queue_var.set(queue)

        formatted_prompt = ""
        if recipe_context:
            formatted_prompt += f"Recipe Context:\n{recipe_context}\n\n"
        formatted_prompt += f"Page Context: {page_context}\n"
        formatted_prompt += f"User message: {prompt}"

        started_at = time.perf_counter()
        sid = _short_session(session_id)
        logger.info(
            f"[{sid}] Chat started (page={page_context}, recipe={recipe_id or 'none'}, history={len(history or [])})"
        )

        # Create an async task to run the agent
        async def run_agent():
            try:
                # Check if session already exists, else create it
                session = await self.sessions.get_session(app_name="EasyBake", user_id="default_user", session_id=session_id)
                if session is None:
                    session = await self.sessions.create_session(app_name="EasyBake", user_id="default_user", session_id=session_id)
                    if history:
                        for item in history:
                            role = item.role if item.role in ["user", "model"] else "user"
                            author = "user" if role == "user" else "root_router_agent"
                            event = Event(
                                author=author,
                                message=types.Content(role=role, parts=[types.Part.from_text(text=item.content)])
                            )
                            await self.sessions.append_event(session, event)
                    logger.debug(f"[{sid}] Session created (seeded={len(history or [])})")
                else:
                    logger.debug(f"[{sid}] Session resumed")

                msg = types.Content(parts=[types.Part.from_text(text=formatted_prompt)])

                seen_agents: set[str] = set()
                active_agents: list[str] = []
                tool_call_count = 0

                async for event in self.runner.run_async(user_id="default_user", session_id=session.id, new_message=msg):
                    author = event.author

                    if author and author != "user" and author not in seen_agents:
                        seen_agents.add(author)
                        active_agents.append(author)

                    if event.actions and event.actions.transfer_to_agent:
                        logger.debug(
                            f"[{sid}] Delegated: {author} -> {event.actions.transfer_to_agent}"
                        )

                    if event.actions and event.actions.escalate:
                        logger.debug(f"[{sid}] Escalated: {author}")

                    function_calls = event.get_function_calls()
                    if function_calls:
                        for fc in function_calls:
                            if fc.name == "transfer_to_agent":
                                continue
                            tool_call_count += 1
                            arg_keys = _format_tool_arg_keys(fc.args)
                            logger.debug(f"[{sid}] Tool call: {fc.name}({arg_keys}) by {author}")

                    function_responses = event.get_function_responses()
                    if function_responses:
                        for fr in function_responses:
                            if fr.name == "transfer_to_agent":
                                continue
                            resp = fr.response
                            if isinstance(resp, dict) and resp.get("status") == "error":
                                logger.warning(
                                    f"[{sid}] Tool error: {fr.name} -> {resp.get('error', 'unknown')}"
                                )
                            else:
                                status = resp.get("status", "ok") if isinstance(resp, dict) else "ok"
                                logger.debug(f"[{sid}] Tool result: {fr.name} -> {status}")

                    text_chunk = None
                    if event.content and event.content.parts:
                        for part in event.content.parts:
                            t = getattr(part, "text", None)
                            if t:
                                text_chunk = t
                                break

                    if text_chunk:
                        await queue.put({"type": "text", "delta": text_chunk})

                duration_ms = round((time.perf_counter() - started_at) * 1000)
                flow = " -> ".join(active_agents) if active_agents else "none"
                logger.info(
                    f"[{sid}] Chat completed ({flow}, tools={tool_call_count}, {duration_ms}ms)"
                )
            except Exception as e:
                duration_ms = round((time.perf_counter() - started_at) * 1000)
                logger.error(
                    f"[{sid}] Chat failed ({duration_ms}ms): {e}",
                    exc_info=True,
                )
                await queue.put({"type": "error", "message": "AI assistant encountered an error. Please try again."})
            finally:
                await queue.put("[DONE]")

        # Start the runner task in the background
        asyncio.create_task(run_agent())

        while True:
            try:
                item = await asyncio.wait_for(
                    queue.get(),
                    timeout=STREAM_KEEPALIVE_INTERVAL_SECONDS,
                )
            except asyncio.TimeoutError:
                yield {"type": "keepalive"}
                continue
            yield item
            if item == "[DONE]":
                break


# Global singleton instance of AgentService
agent_service = AgentService()
