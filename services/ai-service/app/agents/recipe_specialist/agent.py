from google.adk import Agent
from app.agents.loader import load_agent_instruction
from app.agents.tools import search_user_recipes, create_recipe, display_recipes
from app.core.config import get_settings

recipe_specialist_instruction = load_agent_instruction(__file__)


def get_recipe_specialist_agent(model: str | None = None, tools: list | None = None) -> Agent:
    if tools is None:
        tools = [search_user_recipes, create_recipe, display_recipes]
    return Agent(
        name="recipe_specialist_agent",
        description="Specialist for generating new recipes or searching the user's recipe library.",
        model=model or get_settings().gemini_model,
        instruction=recipe_specialist_instruction,
        tools=tools,
    )
