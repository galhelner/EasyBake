import asyncio
from app.agents import tools
from app.schemas.requests import ShoppingListItemInput


async def test_add_to_shopping_list_emits_sse_event_and_forwards_auth(monkeypatch):
    captured = {}

    async def fake_post(path, payload, auth_token=None, timeout=30.0):
        captured["path"] = path
        captured["payload"] = payload
        captured["auth_token"] = auth_token
        return [{"name": "Flour", "amount": "2 cups"}]

    monkeypatch.setattr(tools, "post_recipe_internal", fake_post)

    queue: asyncio.Queue = asyncio.Queue()
    tok_auth = tools.auth_token_var.set("Bearer jwt-123")
    tok_queue = tools.stream_queue_var.set(queue)
    try:
        result = await tools.add_to_shopping_list([ShoppingListItemInput(name="Flour", amount="2 cups")])
    finally:
        tools.auth_token_var.reset(tok_auth)
        tools.stream_queue_var.reset(tok_queue)

    assert result["status"] == "success"
    assert captured["path"] == "/chat/internal/shopping-list/add"
    assert captured["auth_token"] == "Bearer jwt-123"
    assert captured["payload"] == {"items": [{"name": "Flour", "amount": "2 cups"}]}
    assert queue.get_nowait() == {
        "type": "shoppingListAdded",
        "items": [{"name": "Flour", "amount": "2 cups"}],
    }


async def test_display_recipes_pushes_search_results_event():
    queue: asyncio.Queue = asyncio.Queue()
    tok_queue = tools.stream_queue_var.set(queue)
    try:
        item = tools.SearchResultRecipeInput(
            id="r-1",
            title="Brioche",
            healthScore=72,
            imageUrl="https://example.com/brioche.jpg",
            ingredients=["flour", "butter"],
        )
        result = await tools.display_recipes([item])
    finally:
        tools.stream_queue_var.reset(tok_queue)

    assert result == {"status": "success"}
    event = queue.get_nowait()
    assert event["type"] == "searchResults"
    assert event["recipes"][0]["title"] == "Brioche"
