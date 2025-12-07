from pydantic import BaseModel, Field
from typing import List, Optional, Dict, Any

class QueryRequest(BaseModel):
    question: str = Field(..., min_length=1, max_length=1000, description="The search query")

class Source(BaseModel):
    title: str
    url: str
    domain: str
    snippet: str
    icon: str

class Image(BaseModel):
    url: str
    title: str
    source: str

class Step(BaseModel):
    id: str
    status: str = Field(..., pattern="^(pending|processing|completed|error)$")
    description: str
    progress: int = Field(0, ge=0, le=100)

class QueryResponse(BaseModel):
    answer: str
    sources: List[Source]
    images: List[Image]
    steps: List[Step]
    related_questions: List[str]

class WebSocketMessage(BaseModel):
    type: str
    data: Dict[str, Any]

class ErrorResponse(BaseModel):
    error: str
    message: str