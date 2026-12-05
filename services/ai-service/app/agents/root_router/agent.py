from google.adk import Agent
from app.agents.loader import load_agent_instruction
from app.agents.recipe_specialist.agent import get_recipe_specialist_agent
from app.agents.shopping_list_specialist.agent import get_shopping_list_specialist_agent
from app.agents.kitchen_assistant.agent import get_kitchen_assistant_agent
from app.core.config import get_settings

root_router_instruction = load_agent_instruction(__file__)


def get_root_router_agent(model: str | None = None, sub_agents: list | None = None) -> Agent:
    if sub_agents is None:
        sub_agents = [
            get_recipe_specialist_agent(),
            get_shopping_list_specialist_agent(),
            get_kitchen_assistant_agent(),
        ]
    return Agent(
        name="root_router_agent",
        description="Coordinator router agent that delegates user requests to the appropriate specialist agent.",
        model=model or get_settings().gemini_model,
        instruction=root_router_instruction,
        sub_agents=sub_agents,
    )
