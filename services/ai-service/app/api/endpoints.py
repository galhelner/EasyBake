import base64
import binascii
from typing import Optional

from fastapi import APIRouter, HTTPException, Header
from app.core.logger import get_logger
from app.schemas.chat import AgentChatRequest
from app.schemas.ingredient import (
    IngredientSchema,
    TranslateIngredientsRequest,
    TranslateIngredientsResponse,
)
from app.schemas.recipe import (
    RecipeSchema,
    TranslateRecipeRequest,
    TranslateRecipeResponse,
)
from app.schemas.requests import (
    ImageRecipeRequest,
    EmbeddingRequest,
    EmbeddingResponse,
    HealthScoreRequest,
    HealthScoreResponse,
    RecipeOfTheDayRequest,
    RecipeOfTheDayResponse,
)
from app.services.llm_service import (
    calculate_health_score,
    generate_ingredients_archive,
    translate_ingredients,
    translate_recipe,
    generate_embedding,
    generate_recipe_from_image,
    generate_recipe_of_the_day,
)
from app.services.agent_service import agent_service
from app.utils.helpers import (
    streaming_response,
    stream_agent_sse_events,
    http_exception_from_error,
)

router = APIRouter()
logger = get_logger()


@router.post("/agent/chat")
async def agent_chat_endpoint(
    payload: AgentChatRequest,
    authorization: Optional[str] = Header(None),
):
    logger.info("Received request for: /api/agent/chat")
    event_stream = agent_service.chat_stream(
        prompt=payload.prompt,
        page_context=payload.page_context,
        session_id=payload.session_id,
        recipe_context=payload.recipe_context,
        recipe_id=payload.recipe_id,
        authorization=authorization,
        history=payload.history,
    )
    return streaming_response(stream_agent_sse_events(event_stream))


@router.post("/generate-recipe-from-image", response_model=RecipeSchema)
async def generate_recipe_from_image_endpoint(payload: ImageRecipeRequest):
    logger.info("Received request for: /api/generate-recipe-from-image")
    try:
        image_bytes = base64.b64decode(payload.image_base64, validate=True)
    except binascii.Error:
        raise HTTPException(status_code=400, detail="Invalid image payload")

    if not image_bytes:
        raise HTTPException(status_code=400, detail="Image payload is empty")

    try:
        image_recipe = await generate_recipe_from_image(image_bytes, payload.mime_type)
        if not image_recipe.can_create or image_recipe.recipe is None:
            raise HTTPException(
                status_code=422,
                detail=image_recipe.error_message or "Unable to create a recipe from this image.",
            )

        return image_recipe.recipe
    except HTTPException:
        raise
    except Exception as e:
        raise http_exception_from_error(e)


@router.post("/embeddings", response_model=EmbeddingResponse)
async def embeddings_endpoint(payload: EmbeddingRequest):
    logger.info("Received request for: /api/embeddings")
    try:
        embedding = await generate_embedding(payload.text)
        logger.info("Embedding generation successful.")
        return EmbeddingResponse(embedding=embedding)
    except Exception as e:
        raise http_exception_from_error(e)


@router.post("/analyze-health-score", response_model=HealthScoreResponse)
async def analyze_health_score_endpoint(payload: HealthScoreRequest):
    logger.info("Received request for: /api/analyze-health-score")
    try:
        score = await calculate_health_score(
            payload.title,
            payload.ingredients,
            payload.instructions,
        )
        return HealthScoreResponse(health_score=score)
    except Exception as e:
        raise http_exception_from_error(e)


@router.post("/generate-ingredients", response_model=list[IngredientSchema])
async def generate_ingredients_endpoint():
    logger.info("Received request for: /api/generate-ingredients")

    try:
        return await generate_ingredients_archive()
    except Exception as e:
        raise http_exception_from_error(e)


@router.post("/translate-ingredients", response_model=TranslateIngredientsResponse)
async def translate_ingredients_endpoint(payload: TranslateIngredientsRequest):
    logger.info(f"Received request for: /api/translate-ingredients (count={len(payload.ingredients)})")

    try:
        translated = await translate_ingredients(payload.ingredients)
        return TranslateIngredientsResponse(ingredients=translated)
    except Exception as e:
        raise http_exception_from_error(e)


@router.post("/translate-recipe", response_model=TranslateRecipeResponse)
async def translate_recipe_endpoint(payload: TranslateRecipeRequest):
    logger.info(f"Received request for: /api/translate-recipe (title={payload.title!r})")

    try:
        return await translate_recipe(payload)
    except Exception as e:
        raise http_exception_from_error(e)


@router.post("/recipe-of-the-day", response_model=RecipeOfTheDayResponse)
async def recipe_of_the_day_endpoint(payload: RecipeOfTheDayRequest):
    logger.info(f"Received request for: /api/recipe-of-the-day (date={payload.date})")
    try:
        recipe, recipe_he, pierre_message, pierre_message_he = await generate_recipe_of_the_day(
            date_str=payload.date,
            recent_titles=payload.recent_titles,
        )
        return RecipeOfTheDayResponse(
            recipe=recipe,
            recipe_he=recipe_he,
            pierre_message=pierre_message,
            pierre_message_he=pierre_message_he,
        )
    except Exception as e:
        raise http_exception_from_error(e)
