import base64
from types import SimpleNamespace
from fastapi.testclient import TestClient
from app.main import app
from app.api import endpoints

client = TestClient(app)


def test_health_check():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "AI Service is running"}


def test_generate_recipe_from_image_rejects_invalid_base64():
    response = client.post(
        "/api/generate-recipe-from-image",
        json={"image_base64": "not-valid-base64!!!", "mime_type": "image/jpeg"},
    )
    assert response.status_code == 400
    assert response.json()["detail"] == "Invalid image payload"


def test_generate_recipe_from_image_returns_422_when_not_a_recipe(monkeypatch):
    async def fake_generate(image_bytes, mime_type):
        return SimpleNamespace(can_create=False, recipe=None, error_message="Not food")

    monkeypatch.setattr(endpoints, "generate_recipe_from_image", fake_generate)

    encoded = base64.b64encode(b"fake-image-bytes").decode("ascii")
    response = client.post(
        "/api/generate-recipe-from-image",
        json={"image_base64": encoded, "mime_type": "image/jpeg"},
    )
    assert response.status_code == 422
    assert response.json()["detail"] == "Not food"


def test_embeddings_endpoint(monkeypatch):
    async def fake_embedding(text):
        return [0.25, 0.75]

    monkeypatch.setattr(endpoints, "generate_embedding", fake_embedding)

    response = client.post("/api/embeddings", json={"text": "sourdough bread"})
    assert response.status_code == 200
    assert response.json() == {"embedding": [0.25, 0.75]}
