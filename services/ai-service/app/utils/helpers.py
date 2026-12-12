import json
import re
from collections.abc import AsyncIterator
from fastapi import HTTPException
from fastapi.responses import StreamingResponse
from app.core.logger import get_logger

logger = get_logger()

SSE_HEADERS = {
    "Cache-Control": "no-cache",
    "Connection": "keep-alive",
    "X-Accel-Buffering": "no",
}

METADATA_DELIMITER = "---METADATA---"


async def stream_agent_sse_events(event_stream: AsyncIterator[dict | str]) -> AsyncIterator[str]:
    """Stream agent text and structured tool events as SSE frames, splitting ---METADATA--- safely."""
    delimiter_len = len(METADATA_DELIMITER)
    lookback_size = delimiter_len - 1

    metadata_buffer = ""
    found_delimiter = False
    pending_text = ""

    try:
        async for item in event_stream:
            if item == "[DONE]":
                if pending_text and not found_delimiter:
                    yield f"data: {json.dumps({'delta': pending_text, 'type': 'text'})}\n\n"
                if metadata_buffer.strip():
                    try:
                        metadata_obj = json.loads(metadata_buffer.strip())
                        yield f"data: {json.dumps({'type': 'metadata', **metadata_obj})}\n\n"
                    except json.JSONDecodeError:
                        pass
                yield "data: [DONE]\n\n"
                break

            if not isinstance(item, dict):
                continue

            if item.get("type") == "keepalive":
                yield ": keepalive\n\n"
                continue

            if item.get("type") != "text":
                yield f"data: {json.dumps(item)}\n\n"
                continue

            chunk_str = str(item.get("delta", ""))
            if not found_delimiter:
                search_space = pending_text + chunk_str
                delimiter_index = search_space.find(METADATA_DELIMITER)

                if delimiter_index == -1:
                    if len(search_space) > lookback_size:
                        text_to_yield = search_space[:-lookback_size]
                        if text_to_yield:
                            yield f"data: {json.dumps({'delta': text_to_yield, 'type': 'text'})}\n\n"
                        pending_text = search_space[-lookback_size:]
                    else:
                        pending_text = search_space
                else:
                    text_before_delimiter = search_space[:delimiter_index]
                    if text_before_delimiter:
                        yield f"data: {json.dumps({'delta': text_before_delimiter, 'type': 'text'})}\n\n"
                    metadata_buffer = search_space[delimiter_index + delimiter_len:].lstrip("\n")
                    found_delimiter = True
                    pending_text = ""
            else:
                metadata_buffer += chunk_str
    except Exception as e:
        logger.error(f"SSE generator failed: {e}", exc_info=True)
        yield f"data: {json.dumps({'type': 'error', 'message': 'AI stream interrupted. Please try again.'})}\n\n"
        yield "data: [DONE]\n\n"


def streaming_response(stream: object) -> StreamingResponse:
    return StreamingResponse(
        stream,
        media_type="text/event-stream",
        headers=SSE_HEADERS,
    )


def http_exception_from_error(error: Exception) -> HTTPException:
    error_message = str(error)
    if "RESOURCE_EXHAUSTED" in error_message or "quota" in error_message.lower():
        retry_after_match = re.search(r"retry in ([0-9]+(?:\.[0-9]+)?)s", error_message, re.IGNORECASE)
        retry_after_seconds = None
        if retry_after_match:
            retry_after_seconds = str(max(1, round(float(retry_after_match.group(1)))))

        headers = {"Retry-After": retry_after_seconds} if retry_after_seconds else None
        logger.warning(f"Rate limit / quota exhausted: {error_message}")
        return HTTPException(
            status_code=429,
            detail=error_message,
            headers=headers,
        )

    logger.error(f"Unhandled endpoint error: {error}", exc_info=error)
    return HTTPException(status_code=500, detail=error_message)


def strip_markdown_json_fences(raw_text: str) -> str:
    cleaned = raw_text.strip()
    cleaned = re.sub(r"^```(?:json)?\s*", "", cleaned, flags=re.IGNORECASE)
    cleaned = re.sub(r"\s*```$", "", cleaned)
    return cleaned.strip()
