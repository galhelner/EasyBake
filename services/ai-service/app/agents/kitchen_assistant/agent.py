from google.adk import Agent
from app.agents.loader import load_agent_instruction
from app.core.config import get_settings

kitchen_assistant_instruction = load_agent_instruction(__file__)


def get_kitchen_assistant_agent(model: str | None = None) -> Agent:
    return Agent(
        name="kitchen_assistant_agent",
        description="Specialist for general kitchen assistance, ingredient substitutions, general culinary advice, and recipe health audits.",
        model=model or get_settings().gemini_model,
        instruction=kitchen_assistant_instruction,
    )
