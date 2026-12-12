import asyncio
import json
import time
from functools import lru_cache
from pathlib import Path
from typing import Literal, TypeVar

from google import genai
from google.genai import types
from google.genai.errors import APIError
from pydantic import BaseModel, TypeAdapter

from app.core.config import get_settings
from app.core.logger import get_logger
from app.schemas.ingredient import IngredientSchema, TranslateIngredientsResponse
from app.schemas.recipe import (
    ImageRecipeExtractionSchema,
    RecipeSchema,
    TranslateRecipeRequest,
    TranslateRecipeResponse,
)
from app.schemas.requests import HealthScoreResponse
from app.utils.helpers import strip_markdown_json_fences

settings = get_settings()
MODEL_NAME = settings.gemini_model
FALLBACK_MODEL_NAME = settings.gemini_fallback_model
EMBEDDING_DIM = settings.gemini_embedding_dim

INSTRUCTIONS_DIR = Path(__file__).resolve().parents[1] / "instructions"
RECIPE_CREATOR_INSTRUCTION_PATH = (
    Path(__file__).resolve().parents[1] / "agents" / "recipe_specialist" / "recipe_creator.md"
)
logger = get_logger()
FALLBACK_COOLDOWN_SECONDS = 180.0
_model_unavailable_until: dict[str, float] = {}

SchemaT = TypeVar("SchemaT", bound=BaseModel)
IngredientListAdapter = TypeAdapter(list[IngredientSchema])


@lru_cache(maxsize=1)
def get_genai_client() -> genai.Client:
    return genai.Client(api_key=get_settings().gemini_api_key)


@lru_cache(maxsize=None)
def _load_instruction(filename: str) -> str:
    return (INSTRUCTIONS_DIR / filename).read_text(encoding="utf-8")


def format_error_summary(error: Exception) -> str:
    """Return a concise single-line summary of an exception without verbose multi-line payloads."""
    target: Exception = error
    last_attempt = getattr(error, "last_attempt", None)
    if last_attempt is not None and hasattr(last_attempt, "exception"):
        inner = last_attempt.exception()
        if isinstance(inner, Exception):
            target = inner

    code = getattr(target, "code", None)
    status = getattr(target, "status", None)
    message = getattr(target, "message", None)

    if code is not None or status or message:
        parts = [str(part) for part in (code, status, message) if part]
        summary = " - ".join(parts)
    else:
        summary = f"{type(target).__name__}: {target}"

    single_line = " ".join(summary.split())
    return single_line[:200] + ("..." if len(single_line) > 200 else "")


def is_fallback_worthy_error(error: Exception) -> bool:
    """Return True when an error indicates transient model unavailability or rate limiting."""
    target: Exception = error
    last_attempt = getattr(error, "last_attempt", None)
    if last_attempt is not None and hasattr(last_attempt, "exception"):
        inner = last_attempt.exception()
        if isinstance(inner, Exception):
            target = inner

    if isinstance(target, APIError) and getattr(target, "code", None) in (429, 503):
        return True

    message = str(target)
    return any(token in message for token in ("503", "UNAVAILABLE", "429", "RESOURCE_EXHAUSTED"))


def mark_model_unavailable(
    model_name: str,
    cooldown_seconds: float = FALLBACK_COOLDOWN_SECONDS,
) -> None:
    """Record a transient failure cooldown for a primary model."""
    if model_name:
        _model_unavailable_until[model_name] = time.monotonic() + cooldown_seconds


def get_effective_model(primary_model: str, fallback_model: str | None) -> str:
    """Return fallback_model while primary_model is in cooldown, otherwise primary_model."""
    if (
        fallback_model
        and fallback_model != primary_model
        and time.monotonic() < _model_unavailable_until.get(primary_model, 0.0)
    ):
        return fallback_model
    return primary_model


def _generate_content_with_fallback(
    *,
    contents: object,
    config: types.GenerateContentConfig,
    model: str | None = None,
):
    cfg = get_settings()
    primary_model = model or cfg.gemini_model
    fallback_model = cfg.gemini_fallback_model
    active_model = get_effective_model(primary_model, fallback_model)
    client = get_genai_client()

    try:
        return client.models.generate_content(
            model=active_model,
            contents=contents,
            config=config,
        )
    except Exception as error:
        if (
            not fallback_model
            or active_model == fallback_model
            or not is_fallback_worthy_error(error)
        ):
            raise
        mark_model_unavailable(primary_model)
        logger.warning(
            f"Primary model '{active_model}' failed ({format_error_summary(error)}); "
            f"falling back to '{fallback_model}'."
        )
        return client.models.generate_content(
            model=fallback_model,
            contents=contents,
            config=config,
        )


def _generate_structured_content(
    contents: str,
    system_instruction: str,
    response_schema: type[SchemaT],
) -> SchemaT:
    response = _generate_content_with_fallback(
        contents=contents,
        config=types.GenerateContentConfig(
            system_instruction=system_instruction,
            response_mime_type="application/json",
            response_schema=response_schema,
        ),
    )

    parsed_response = response.parsed
    if parsed_response is None:
        raise ValueError("Gemini returned an unparseable structured response")

    return parsed_response


def _extract_embedding_values(response: object) -> list[float]:
    embeddings = getattr(response, "embeddings", None)
    if embeddings:
        first_embedding = embeddings[0]
        values = getattr(first_embedding, "values", None)
        if values is not None:
            return [float(value) for value in values]

    embedding = getattr(response, "embedding", None)
    if embedding is not None:
        values = getattr(embedding, "values", None)
        if values is not None:
            return [float(value) for value in values]

    raise ValueError("Gemini returned an unexpected embedding response")


def _generate_embedding_sync(text: str) -> list[float]:
    dim = get_settings().gemini_embedding_dim
    client = get_genai_client()

    try:
        response = client.models.embed_content(
            model="gemini-embedding-001",
            contents=text,
            config=types.EmbedContentConfig(output_dimensionality=dim),
        )
    except TypeError:
        # Backward compatibility for older SDK variants that do not expose embed config.
        response = client.models.embed_content(
            model="gemini-embedding-001",
            contents=text,
        )

    values = _extract_embedding_values(response)

    if len(values) == dim:
        return values

    if len(values) > dim:
        return values[:dim]

    raise ValueError(
        f"Gemini returned {len(values)} embedding dimensions, expected at least {dim}"
    )


async def generate_recipe(prompt: str) -> RecipeSchema:
    instruction = RECIPE_CREATOR_INSTRUCTION_PATH.read_text(encoding="utf-8")
    recipe = await asyncio.to_thread(
        _generate_structured_content,
        prompt,
        instruction,
        RecipeSchema,
    )
    ingredient_names = [ingredient.name for ingredient in recipe.ingredients]
    score = await calculate_health_score(recipe.title, ingredient_names, recipe.instructions)
    recipe.healthScore = score
    return recipe


def _generate_recipe_from_image_sync(
    image_bytes: bytes,
    mime_type: str,
) -> ImageRecipeExtractionSchema:
    response = _generate_content_with_fallback(
        contents=[types.Part.from_bytes(data=image_bytes, mime_type=mime_type)],
        config=types.GenerateContentConfig(
            system_instruction=_load_instruction("image_recipe_creator.md"),
            response_mime_type="application/json",
            response_schema=ImageRecipeExtractionSchema,
        ),
    )

    parsed_response = response.parsed
    if parsed_response is None:
        raise ValueError("Gemini returned an unparseable image recipe response")

    return parsed_response


async def generate_recipe_from_image(
    image_bytes: bytes,
    mime_type: str,
) -> ImageRecipeExtractionSchema:
    return await asyncio.to_thread(
        _generate_recipe_from_image_sync,
        image_bytes,
        mime_type,
    )


async def generate_embedding(text: str) -> list[float]:
    embedding = await asyncio.to_thread(_generate_embedding_sync, text)
    logger.debug(f"Embedding generated (dims={len(embedding)})")
    return embedding


def _calculate_health_score_sync(
    title: str,
    ingredients: list[str],
    instructions: list[str],
) -> int:
    response = _generate_content_with_fallback(
        contents=(
            f"Title: {title}\n"
            f"Ingredients: {', '.join(ingredients)}\n"
            f"Instructions: {' '.join(instructions)}"
        ),
        config=types.GenerateContentConfig(
            system_instruction=(
                "Analyze the nutritional balance of the provided recipe. "
                "Return a single integer between 0-100. "
                "High protein/fiber/veg = high score. "
                "High sugar/trans-fat/processed = low score."
            ),
            response_mime_type="application/json",
            response_schema=HealthScoreResponse,
        ),
    )

    parsed_response = response.parsed
    if parsed_response is None:
        raise ValueError("Gemini returned an unparseable health score response")

    score = int(parsed_response.health_score)
    return max(0, min(100, score))


async def calculate_health_score(
    title: str,
    ingredients: list[str],
    instructions: list[str],
) -> int:
    score = await asyncio.to_thread(
        _calculate_health_score_sync,
        title,
        ingredients,
        instructions,
    )
    logger.debug(f"Calculated health score (title={title!r}, score={score})")
    return score


def _extract_text_from_generative_response(response: object) -> str:
    response_text = getattr(response, "text", None)
    if isinstance(response_text, str) and response_text.strip():
        return response_text

    candidates = getattr(response, "candidates", None)
    if candidates:
        for candidate in candidates:
            content = getattr(candidate, "content", None)
            parts = getattr(content, "parts", None)
            if not parts:
                continue

            text_parts: list[str] = []
            for part in parts:
                part_text = getattr(part, "text", None)
                if isinstance(part_text, str) and part_text.strip():
                    text_parts.append(part_text)

            if text_parts:
                return "".join(text_parts)

    raise ValueError("Gemini returned no text for ingredient generation")


def _generate_ingredients_archive_sync() -> list[IngredientSchema]:
    response = _generate_content_with_fallback(
        contents="Generate the ingredient archive now.",
        config=types.GenerateContentConfig(
            system_instruction=_load_instruction("ingredient_generator.md"),
        ),
    )
    raw_text = _extract_text_from_generative_response(response)
    cleaned_text = strip_markdown_json_fences(raw_text)

    try:
        payload = json.loads(cleaned_text)
    except json.JSONDecodeError as error:
        raise ValueError("Gemini returned invalid ingredient JSON") from error

    ingredients = IngredientListAdapter.validate_python(payload)
    if len(ingredients) < 150:
        raise ValueError("Gemini returned fewer than 150 ingredients")

    return ingredients


async def generate_ingredients_archive() -> list[IngredientSchema]:
    return await asyncio.to_thread(_generate_ingredients_archive_sync)


def _translate_recipe_to_hebrew_sync(recipe: RecipeSchema) -> RecipeSchema:
    try:
        translated = _generate_structured_content(
            contents=json.dumps(recipe.model_dump(), ensure_ascii=False),
            system_instruction=_load_instruction("recipe_translator.md"),
            response_schema=RecipeSchema,
        )
        return translated.model_copy(update={"healthScore": recipe.healthScore})
    except Exception as exc:
        logger.warning(f"Failed to translate Recipe of the Day to Hebrew: {format_error_summary(exc)}")
        return recipe


def _generate_pierre_announcement_sync(recipe_title: str, date_str: str, language: str = "English") -> str:
    try:
        response = _generate_content_with_fallback(
            contents=(
                f"Date: {date_str}\n"
                f"Today's Recipe of the Day is: {recipe_title}\n"
                f"Language: {language}"
            ),
            config=types.GenerateContentConfig(
                system_instruction=_load_instruction("pierre_announcement.md"),
            ),
        )
        text = _extract_text_from_generative_response(response).strip()
        if text:
            return text
    except Exception as exc:
        logger.warning(
            f"Failed to generate Pierre announcement ({language}) for {recipe_title}: "
            f"{format_error_summary(exc)}"
        )

    if language.lower() == "hebrew":
        return f"שלום אופים! מתכון היום הוא {recipe_title}. לחצו למטה כדי לצפות במתכון המלא או לשמור אותו אצלכם!"
    return f"Bonjour bakers! Today's Recipe of the Day is {recipe_title}. Tap below to view the full recipe or save it to your collection!"


async def generate_recipe_of_the_day(
    date_str: str,
    recent_titles: list[str] | None = None,
) -> tuple[RecipeSchema, RecipeSchema, str, str]:
    avoid_clause = ""
    cleaned_titles = [t.strip() for t in (recent_titles or []) if t and t.strip()]
    if cleaned_titles:
        avoid_clause = f"\nDo NOT repeat or closely resemble any of these recent recipes: {', '.join(cleaned_titles)}.\n"

    prompt = _load_instruction("recipe_of_the_day.md").format(
        date_str=date_str,
        avoid_clause=avoid_clause,
    )

    recipe_en = await generate_recipe(prompt)
    recipe_he, pierre_message_en = await asyncio.gather(
        asyncio.to_thread(_translate_recipe_to_hebrew_sync, recipe_en),
        asyncio.to_thread(_generate_pierre_announcement_sync, recipe_en.title, date_str, "English"),
    )
    pierre_message_he = await asyncio.to_thread(
        _generate_pierre_announcement_sync,
        recipe_he.title,
        date_str,
        "Hebrew",
    )
    return recipe_en, recipe_he, pierre_message_en, pierre_message_he


def _translate_ingredients_sync(names: list[str]) -> list[IngredientSchema]:
    cleaned = [name.strip() for name in names if name and name.strip()]
    if not cleaned:
        return []

    translated = _generate_structured_content(
        contents=json.dumps(cleaned, ensure_ascii=False),
        system_instruction=_load_instruction("ingredient_translator.md"),
        response_schema=TranslateIngredientsResponse,
    )
    return translated.ingredients


async def translate_ingredients(names: list[str]) -> list[IngredientSchema]:
    return await asyncio.to_thread(_translate_ingredients_sync, names)


def _translate_recipe_bilingual_sync(payload: TranslateRecipeRequest) -> TranslateRecipeResponse:
    translated = _generate_structured_content(
        contents=json.dumps(payload.model_dump(), ensure_ascii=False),
        system_instruction=_load_instruction("bilingual_recipe_translator.md"),
        response_schema=TranslateRecipeResponse,
    )
    should_keep_empty_instructions = (
        not payload.generate_missing_instructions
        and len([s for s in payload.instructions if s and s.strip()]) == 0
    )
    en_updates: dict = {"healthScore": payload.healthScore}
    he_updates: dict = {"healthScore": payload.healthScore}
    if should_keep_empty_instructions:
        en_updates["instructions"] = []
        he_updates["instructions"] = []

    return TranslateRecipeResponse(
        en=translated.en.model_copy(update=en_updates),
        he=translated.he.model_copy(update=he_updates),
    )


async def translate_recipe(payload: TranslateRecipeRequest) -> TranslateRecipeResponse:
    return await asyncio.to_thread(_translate_recipe_bilingual_sync, payload)


class ChatStatusResponse(BaseModel):
    intent: Literal["CREATE_RECIPE", "SEARCH_RECIPES", "ADD_TO_SHOPPING_LIST", "KITCHEN_ASSISTANT"]
    message: str


def _generate_chat_status_sync(prompt: str, page_context: str) -> ChatStatusResponse:
    fast_model = settings.gemini_fallback_model or settings.gemini_model
    response = get_genai_client().models.generate_content(
        model=fast_model,
        contents=f"page_context: {page_context}\nuser_message: {prompt}",
        config=types.GenerateContentConfig(
            system_instruction=_load_instruction("chat_status.md"),
            temperature=0.2,
            max_output_tokens=120,
            response_mime_type="application/json",
            response_schema=ChatStatusResponse,
        ),
    )

    parsed_response = response.parsed
    if parsed_response is None:
        raise ValueError("Model returned empty chat status")
    if isinstance(parsed_response, ChatStatusResponse):
        return parsed_response
    return ChatStatusResponse.model_validate(parsed_response)


async def generate_chat_status(prompt: str, page_context: str) -> ChatStatusResponse:
    return await asyncio.to_thread(_generate_chat_status_sync, prompt, page_context)
