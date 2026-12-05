import json
from app.utils.helpers import stream_agent_sse_events


async def _collect_sse(items):
    async def _gen():
        for item in items:
            yield item

    return [frame async for frame in stream_agent_sse_events(_gen())]


def _parse_frames(frames: list[str]) -> list[dict | str]:
    parsed = []
    for frame in frames:
        assert frame.startswith("data: ")
        assert frame.endswith("\n\n")
        payload = frame[len("data: "):-2]
        parsed.append("[DONE]" if payload == "[DONE]" else json.loads(payload))
    return parsed


async def test_streams_text_and_splits_metadata_across_chunks():
    frames = await _collect_sse([
        {"type": "text", "delta": "Try almond milk instead of"},
        {"type": "text", "delta": " dairy.---META"},
        {"type": "text", "delta": 'DATA---\n{"swaps": ["almond milk"]}'},
        "[DONE]",
    ])
    events = _parse_frames(frames)

    text = "".join(e["delta"] for e in events if isinstance(e, dict) and e.get("type") == "text")
    assert text == "Try almond milk instead of dairy."
    assert {"type": "metadata", "swaps": ["almond milk"]} in events
    assert events[-1] == "[DONE]"


async def test_forwards_structured_tool_events_and_handles_malformed_metadata():
    frames = await _collect_sse([
        {"type": "recipeCreated", "recipe": {"title": "Sourdough"}},
        {"type": "text", "delta": "Done!---METADATA---{not valid json"},
        "[DONE]",
    ])
    events = _parse_frames(frames)

    assert {"type": "recipeCreated", "recipe": {"title": "Sourdough"}} in events
    assert {"delta": "Done!", "type": "text"} in events
    assert not any(isinstance(e, dict) and e.get("type") == "metadata" for e in events)
    assert events[-1] == "[DONE]"


async def test_emits_error_frame_when_stream_raises():
    async def _failing_gen():
        yield {"type": "text", "delta": "Partial"}
        raise RuntimeError("boom")

    frames = [frame async for frame in stream_agent_sse_events(_failing_gen())]
    events = _parse_frames(frames)

    assert any(isinstance(e, dict) and e.get("type") == "error" for e in events)
    assert events[-1] == "[DONE]"


async def test_emits_sse_keepalive_comment_frames():
    frames = await _collect_sse([
        {"type": "keepalive"},
        {"type": "text", "delta": "Hello"},
        "[DONE]",
    ])

    assert frames[0] == ": keepalive\n\n"
    events = _parse_frames(frames[1:])
    assert events == [{"delta": "Hello", "type": "text"}, "[DONE]"]
