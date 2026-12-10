from pydantic import BaseModel, Field


class IngredientSchema(BaseModel):
    name: str = Field(min_length=1)
    nameHe: str = Field(min_length=1)


class TranslateIngredientsRequest(BaseModel):
    ingredients: list[str] = Field(min_length=1)


class TranslateIngredientsResponse(BaseModel):
    ingredients: list[IngredientSchema]
