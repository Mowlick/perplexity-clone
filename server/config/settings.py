import os
from pydantic_settings import BaseSettings
from typing import List

class Settings(BaseSettings):
    # API Keys
    tavily_api_key: str = os.getenv("TAVILY_API_KEY", "")
    gemini_api_key: str = os.getenv("GEMINI_API_KEY", "")
    
    # Server Configuration
    host: str = "0.0.0.0"
    port: int = 8000
    reload: bool = True
    
    # CORS Settings
    allowed_origins: List[str] = ["*"]
    allowed_methods: List[str] = ["*"]
    allowed_headers: List[str] = ["*"]
    
    # Search Configuration
    max_search_results: int = 10
    max_sources_display: int = 9
    max_images_display: int = 6
    max_related_questions: int = 4
    
    # Streaming Configuration
    streaming_delay: float = 0.05  # Delay between chunks for smooth streaming
    words_per_chunk: int = 3  # Words to send per streaming chunk
    
    # Request Configuration
    request_timeout: int = 30
    max_content_length: int = 1000000  # 1MB
    
    # Rate Limiting
    rate_limit_requests: int = 100
    rate_limit_window: int = 3600  # 1 hour
    
    class Config:
        env_file = ".env"
        case_sensitive = False

# Global settings instance
settings = Settings()