from typing import Optional
from pydantic import BaseModel


class ChatHistoryItem(BaseModel):
    role: str
    content: str


class AgentChatRequest(BaseModel):
    prompt: str
    page_context: str
    session_id: str
    recipe_context: Optional[str] = None
    recipe_id: Optional[str] = None
    history: Optional[list[ChatHistoryItem]] = None
