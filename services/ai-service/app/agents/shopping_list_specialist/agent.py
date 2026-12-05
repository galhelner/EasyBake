from google.adk import Agent
from app.agents.loader import load_agent_instruction
from app.agents.tools import add_to_shopping_list, add_recipe_to_shopping_list
from app.core.config import get_settings

shopping_list_instruction = load_agent_instruction(__file__)


def get_shopping_list_specialist_agent(model: str | None = None, tools: list | None = None) -> Agent:
    if tools is None:
        tools = [add_to_shopping_list, add_recipe_to_shopping_list]
    return Agent(
        name="shopping_list_specialist_agent",
        description="Specialist for parsing ingredients and adding items or recipes to the user's shopping list.",
        model=model or get_settings().gemini_model,
        instruction=shopping_list_instruction,
        tools=tools,
    )
