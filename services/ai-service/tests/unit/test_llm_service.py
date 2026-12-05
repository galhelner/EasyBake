from types import SimpleNamespace
from unittest.mock import MagicMock
import pytest
from app.services import llm_service


def test_is_fallback_worthy_error_detects_rate_limit_and_503():
    assert llm_service.is_fallback_worthy_error(RuntimeError("503 UNAVAILABLE")) is True
    assert llm_service.is_fallback_worthy_error(RuntimeError("429 RESOURCE_EXHAUSTED")) is True
    assert llm_service.is_fallback_worthy_error(ValueError("bad input")) is False


async def test_generate_embedding_validates_and_slices_dimensions(monkeypatch):
    mock_client = MagicMock()
    mock_client.models.embed_content.return_value = SimpleNamespace(
        embeddings=[SimpleNamespace(values=[0.1] * 1024)]
    )
    monkeypatch.setattr(llm_service, "get_genai_client", lambda: mock_client)

    result = await llm_service.generate_embedding("chocolate cake")
    assert len(result) == llm_service.get_settings().gemini_embedding_dim


async def test_generate_embedding_raises_when_too_few_dimensions(monkeypatch):
    mock_client = MagicMock()
    mock_client.models.embed_content.return_value = SimpleNamespace(
        embeddings=[SimpleNamespace(values=[0.1] * 10)]
    )
    monkeypatch.setattr(llm_service, "get_genai_client", lambda: mock_client)

    with pytest.raises(ValueError, match="expected at least"):
        await llm_service.generate_embedding("short")


async def test_calculate_health_score_clamps_to_0_100(monkeypatch):
    mock_client = MagicMock()
    mock_client.models.generate_content.return_value = SimpleNamespace(
        parsed=SimpleNamespace(health_score=140)
    )
    monkeypatch.setattr(llm_service, "get_genai_client", lambda: mock_client)

    score = await llm_service.calculate_health_score("Salad", ["lettuce"], ["toss"])
    assert score == 100


def test_sticky_model_fallback_cooldown(monkeypatch):
    llm_service._model_unavailable_until.clear()
    now = 1000.0
    monkeypatch.setattr(llm_service.time, "monotonic", lambda: now)

    assert llm_service.get_effective_model("primary-model", "fallback-model") == "primary-model"

    llm_service.mark_model_unavailable("primary-model", cooldown_seconds=60.0)
    assert llm_service.get_effective_model("primary-model", "fallback-model") == "fallback-model"

    now = 1061.0
    assert llm_service.get_effective_model("primary-model", "fallback-model") == "primary-model"
