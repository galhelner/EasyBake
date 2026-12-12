import logging
from types import SimpleNamespace
from app.services import agent_service as agent_service_module


class _FakeSessions:
    def __init__(self):
        self._store = {}

    async def get_session(self, app_name, user_id, session_id):
        return self._store.get((app_name, user_id, session_id))

    async def create_session(self, app_name, user_id, session_id):
        session = SimpleNamespace(id=session_id)
        self._store[(app_name, user_id, session_id)] = session
        return session

    async def append_event(self, session, event):
        return None


def _make_event(
    *,
    author: str,
    path: str = "",
    transfer_to_agent: str | None = None,
    escalate: bool = False,
    function_calls: list | None = None,
    function_responses: list | None = None,
    text: str | None = None,
):
    parts = [SimpleNamespace(text=text)] if text else []
    actions = (
        SimpleNamespace(transfer_to_agent=transfer_to_agent, escalate=escalate)
        if (transfer_to_agent or escalate)
        else None
    )
    return SimpleNamespace(
        author=author,
        node_info=SimpleNamespace(path=path),
        actions=actions,
        content=SimpleNamespace(parts=parts) if parts else None,
        get_function_calls=lambda: function_calls or [],
        get_function_responses=lambda: function_responses or [],
    )


async def test_agent_chat_logs_lifecycle_at_info_and_traces_at_debug(monkeypatch, caplog):
    events = [
        _make_event(
            author="root_router_agent",
            path="root_router_agent",
            transfer_to_agent="recipe_specialist_agent",
            function_calls=[
                SimpleNamespace(name="transfer_to_agent", args={"agent_name": "recipe_specialist_agent"}),
            ],
            function_responses=[
                SimpleNamespace(name="transfer_to_agent", response={}),
            ],
        ),
        _make_event(
            author="recipe_specialist_agent",
            path="root_router_agent/recipe_specialist_agent",
            function_calls=[
                SimpleNamespace(name="search_user_recipes", args={"query": "sourdough", "secret": "xyz"}),
            ],
            function_responses=[
                SimpleNamespace(name="search_user_recipes", response={"status": "success", "results": []}),
            ],
        ),
        _make_event(
            author="recipe_specialist_agent",
            path="root_router_agent/recipe_specialist_agent",
            text="Here are your sourdough recipes.",
        ),
    ]

    class _FakeRunner:
        async def run_async(self, user_id, session_id, new_message):
            for event in events:
                yield event

    service = object.__new__(agent_service_module.AgentService)
    service.sessions = _FakeSessions()
    service.runner = _FakeRunner()

    logger = agent_service_module.logger
    old_level = logger.level
    old_propagate = logger.propagate
    logger.setLevel(logging.DEBUG)
    logger.propagate = True
    try:
        with caplog.at_level(logging.DEBUG, logger="ai_service"):
            collected = [
                item
                async for item in service.chat_stream(
                    prompt="Find my secret sourdough prompt",
                    page_context="recipes",
                    session_id="sess-1",
                )
            ]
    finally:
        logger.setLevel(old_level)
        logger.propagate = old_propagate

    assert any(isinstance(i, dict) and i.get("type") == "text" for i in collected)
    assert collected[-1] == "[DONE]"

    info_messages = [r.message for r in caplog.records if r.levelno == logging.INFO]
    debug_messages = [r.message for r in caplog.records if r.levelno == logging.DEBUG]

    # INFO should have concise start/completion without raw prompt or response text
    assert any("[sess-1] Chat started (page=recipes, recipe=none, history=0)" in m for m in info_messages)
    assert any(
        "[sess-1] Chat completed (root_router_agent -> recipe_specialist_agent, tools=1," in m
        for m in info_messages
    )
    assert all("Find my secret sourdough prompt" not in m for m in info_messages)
    assert all("Here are your sourdough recipes." not in m for m in info_messages)

    # DEBUG should capture internal delegation and tool calls without transfer_to_agent dupes
    assert any("[sess-1] Delegated: root_router_agent -> recipe_specialist_agent" in m for m in debug_messages)
    assert any("[sess-1] Tool call: search_user_recipes(query, secret) by recipe_specialist_agent" in m for m in debug_messages)
    assert any("[sess-1] Tool result: search_user_recipes -> success" in m for m in debug_messages)
    assert not any("transfer_to_agent" in m for m in debug_messages)


async def test_agent_chat_logs_warning_when_tool_returns_error(caplog):
    events = [
        _make_event(
            author="shopping_list_specialist_agent",
            function_responses=[
                SimpleNamespace(
                    name="add_to_shopping_list",
                    response={"status": "error", "error": "Unauthorized"},
                ),
            ],
        ),
    ]

    class _FakeRunner:
        async def run_async(self, user_id, session_id, new_message):
            for event in events:
                yield event

    service = object.__new__(agent_service_module.AgentService)
    service.sessions = _FakeSessions()
    service.runner = _FakeRunner()

    logger = agent_service_module.logger
    old_propagate = logger.propagate
    logger.propagate = True
    try:
        with caplog.at_level(logging.WARNING, logger="ai_service"):
            _ = [
                item
                async for item in service.chat_stream(
                    prompt="Add milk",
                    page_context="shopping_list",
                    session_id="sess-err",
                )
            ]
    finally:
        logger.propagate = old_propagate

    warning_messages = [r.message for r in caplog.records if r.levelno == logging.WARNING]
    assert any(
        "[sess-err] Tool error: add_to_shopping_list -> Unauthorized" in m
        for m in warning_messages
    )


async def test_agent_chat_emits_intent_events_once_per_turn(monkeypatch):
    async def run_events(prompt, events, status_result=None, status_error=None):
        async def fake_generate_chat_status(p, ctx):
            if status_error is not None:
                raise status_error
            return status_result

        monkeypatch.setattr(agent_service_module, "generate_chat_status", fake_generate_chat_status)

        class _FakeRunner:
            async def run_async(self, user_id, session_id, new_message):
                for event in events:
                    yield event

        service = object.__new__(agent_service_module.AgentService)
        service.sessions = _FakeSessions()
        service.runner = _FakeRunner()
        return [
            item
            async for item in service.chat_stream(
                prompt=prompt,
                page_context="home",
                session_id="sess-intent",
            )
        ]

    # Parallel AI status succeeds and emits fluent message without duplicating on tool calls
    create_stream = await run_events(
        "Create a recipe for me",
        [
            _make_event(author="root_router_agent", transfer_to_agent="recipe_specialist_agent"),
            _make_event(
                author="recipe_specialist_agent",
                function_calls=[SimpleNamespace(name="create_recipe", args={"prompt": "cake"})],
            ),
            _make_event(author="recipe_specialist_agent", text="Done!"),
        ],
        status_result=SimpleNamespace(intent="CREATE_RECIPE", message="Whipping up a recipe for you..."),
    )
    assert {"type": "intent", "intent": "CREATE_RECIPE", "message": "Whipping up a recipe for you..."} in create_stream
    assert sum(1 for i in create_stream if isinstance(i, dict) and i.get("type") == "intent") == 1

    # If AI status fails, ADK delegation/tool fallback still emits intent once
    fallback_stream = await run_events(
        "תוסיף חלב לקניות",
        [
            _make_event(author="root_router_agent", transfer_to_agent="shopping_list_specialist_agent"),
            _make_event(
                author="shopping_list_specialist_agent",
                function_calls=[SimpleNamespace(name="add_to_shopping_list", args={"items": []})],
            ),
        ],
        status_error=RuntimeError("timeout"),
    )
    assert fallback_stream.count({"type": "intent", "intent": "ADD_TO_SHOPPING_LIST"}) == 1
