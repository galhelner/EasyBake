from pydantic import BaseModel, Field

from app.schemas.recipe import RecipeSchema


class ShoppingListItemInput(BaseModel):
    name: str = Field(..., description="Name of the ingredient")
    amount: str | None = Field(
        default=None,
        description="Amount or quantity, e.g. '2', '200 g', '1 cup', or null if not specified",
    )


class ImageRecipeRequest(BaseModel):
    image_base64: str = Field(..., min_length=1, description="Base64 encoded recipe image")
    mime_type: str = Field(..., min_length=1, description="Image MIME type, e.g. image/jpeg")


class EmbeddingRequest(BaseModel):
    text: str = Field(..., min_length=1, description="Text to convert into an embedding vector")


class EmbeddingResponse(BaseModel):
    embedding: list[float] = Field(..., description="Embedding vector from gemini-embedding-001")


class HealthScoreRequest(BaseModel):
    title: str = Field(..., min_length=1, description="Recipe title")
    ingredients: list[str] = Field(default_factory=list, description="List of ingredient names")
    instructions: list[str] = Field(default_factory=list, description="Recipe instructions")


class HealthScoreResponse(BaseModel):
    health_score: int = Field(..., ge=0, le=100, description="Calculated recipe health score")


class RecipeOfTheDayRequest(BaseModel):
    date: str = Field(..., min_length=1, description="Target date in YYYY-MM-DD format")
    recent_titles: list[str] = Field(
        default_factory=list,
        description="Recently featured recipe titles to avoid repeating",
    )


class RecipeOfTheDayResponse(BaseModel):
    recipe: RecipeSchema
    recipe_he: RecipeSchema
    pierre_message: str = Field(..., min_length=1, description="Chef Pierre community announcement (English)")
    pierre_message_he: str = Field(..., min_length=1, description="Chef Pierre community announcement (Hebrew)")
