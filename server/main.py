from fastapi import FastAPI, WebSocket, WebSocketDisconnect, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import StreamingResponse
from pydantic import BaseModel
import json
import asyncio
import logging
from typing import Dict, List, Optional
import uvicorn

from services.search_service import SearchService
from services.enhanced_search_service import EnhancedSearchService
from services.websocket_manager import WebSocketManager
from models.query_models import QueryRequest, QueryResponse
from middleware.request_middleware import RequestLoggingMiddleware, RateLimitMiddleware, SecurityMiddleware
from config.settings import settings

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

app = FastAPI(
    title="Perplexity Clone API", 
    version="1.0.0",
    description="A FastAPI backend that replicates Perplexity AI functionality"
)

# Add middleware in order (first added = outermost layer)
app.add_middleware(SecurityMiddleware)
app.add_middleware(RateLimitMiddleware, requests_per_minute=60)
app.add_middleware(RequestLoggingMiddleware)

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins,
    allow_credentials=True,
    allow_methods=settings.allowed_methods,
    allow_headers=settings.allowed_headers,
)

# Initialize services
search_service = SearchService()
websocket_manager = WebSocketManager()

# Initialize services
search_service = EnhancedSearchService()  # Use enhanced service
websocket_manager = WebSocketManager()

@app.on_event("startup")
async def startup_event():
    """Initialize services on startup"""
    logger.info("Starting Perplexity Clone API...")
    try:
        # Test API connections
        if not settings.tavily_api_key:
            logger.warning("TAVILY_API_KEY not found in environment")
        if not settings.gemini_api_key:
            logger.warning("GEMINI_API_KEY not found in environment")
        
        logger.info("API started successfully")
    except Exception as e:
        logger.error(f"Startup error: {e}")

@app.on_event("shutdown")
async def shutdown_event():
    """Cleanup on shutdown"""
    logger.info("Shutting down Perplexity Clone API...")
    try:
        await search_service.cleanup()
        logger.info("Cleanup completed")
    except Exception as e:
        logger.error(f"Shutdown error: {e}")

@app.get("/")
async def root():
    return {
        "message": "Perplexity Clone API is running",
        "version": "1.0.0",
        "endpoints": {
            "health": "/health",
            "query": "/api/query",
            "websocket": "/ws/chat",
            "docs": "/docs"
        }
    }

@app.get("/health")
async def health_check():
    return {"status": "healthy", "service": "perplexity-clone", "timestamp": time.time()}

@app.post("/api/query")
async def query_endpoint(request: QueryRequest):
    """HTTP endpoint for queries with Server-Sent Events streaming"""
    
    if not request.question.strip():
        raise HTTPException(status_code=400, detail="Query cannot be empty")
    
    async def generate_response():
        try:
            async for event in search_service.process_query(request.question):
                # Format as Server-Sent Event
                yield f"data: {json.dumps(event)}\n\n"
        except Exception as e:
            logger.error(f"Error processing query: {e}")
            error_event = {
                "type": "error",
                "data": {"message": str(e)}
            }
            yield f"data: {json.dumps(error_event)}\n\n"
    
    return StreamingResponse(
        generate_response(),
        media_type="text/event-stream",
        headers={
            "Cache-Control": "no-cache",
            "Connection": "keep-alive",
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Headers": "*",
        }
    )

@app.websocket("/ws/chat")
async def websocket_endpoint(websocket: WebSocket):
    """WebSocket endpoint for real-time communication"""
    await websocket_manager.connect(websocket)
    
    try:
        while True:
            # Receive message from client
            data = await websocket.receive_text()
            message = json.loads(data)
            
            query = message.get("query", "").strip()
            if not query:
                await websocket.send_text(json.dumps({
                    "type": "error",
                    "data": {"message": "Query is required"}
                }))
                continue
            
            # Process query and stream results
            try:
                async for event in search_service.process_query(query):
                    await websocket.send_text(json.dumps(event))
            except Exception as e:
                logger.error(f"Error processing WebSocket query: {e}")
                error_event = {
                    "type": "error",
                    "data": {"message": str(e)}
                }
                await websocket.send_text(json.dumps(error_event))
                
    except WebSocketDisconnect:
        websocket_manager.disconnect(websocket)
        logger.info("WebSocket client disconnected")
    except Exception as e:
        logger.error(f"WebSocket error: {e}")
        websocket_manager.disconnect(websocket)

# Additional utility endpoints
@app.get("/api/status")
async def get_status():
    """Get API status and configuration"""
    return {
        "status": "running",
        "version": "1.0.0",
        "features": [
            "web_search",
            "image_search", 
            "ai_generation",
            "real_time_streaming",
            "websocket_support"
        ],
        "endpoints": {
            "health": "/health",
            "query": "/api/query",
            "websocket": "/ws/chat",
            "status": "/api/status"
        }
    }

if __name__ == "__main__":
    import time
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        log_level="info"
    )

@app.on_event("startup")
async def startup_event():
    """Initialize services on startup"""
    logger.info("Starting Perplexity Clone API...")
    try:
        # Test API connections
        if not settings.tavily_api_key:
            logger.warning("TAVILY_API_KEY not found in environment")
        if not settings.gemini_api_key:
            logger.warning("GEMINI_API_KEY not found in environment")
        
        logger.info("API started successfully")
    except Exception as e:
        logger.error(f"Startup error: {e}")

@app.on_event("shutdown")
async def shutdown_event():
    """Cleanup on shutdown"""
    logger.info("Shutting down Perplexity Clone API...")
    try:
        await search_service.cleanup()
        logger.info("Cleanup completed")
    except Exception as e:
        logger.error(f"Shutdown error: {e}")
        _manager = WebSocketManager()

@app.get("/")
async def root():
    return {"message": "Perplexity Clone API is running"}

@app.get("/health")
async def health_check():
    return {"status": "healthy", "service": "perplexity-clone"}

@app.post("/api/query")
async def query_endpoint(request: QueryRequest):
    """HTTP endpoint for queries with Server-Sent Events streaming"""
    
    async def generate_response():
        try:
            async for event in search_service.process_query(request.question):
                # Format as Server-Sent Event
                yield f"data: {json.dumps(event)}\n\n"
        except Exception as e:
            logger.error(f"Error processing query: {e}")
            error_event = {
                "type": "error",
                "data": {"message": str(e)}
            }
            yield f"data: {json.dumps(error_event)}\n\n"
    
    return StreamingResponse(
        generate_response(),
        media_type="text/event-stream",
        headers={
            "Cache-Control": "no-cache",
            "Connection": "keep-alive",
        }
    )

@app.websocket("/ws/chat")
async def websocket_endpoint(websocket: WebSocket):
    """WebSocket endpoint for real-time communication"""
    await websocket_manager.connect(websocket)
    
    try:
        while True:
            # Receive message from client
            data = await websocket.receive_text()
            message = json.loads(data)
            
            query = message.get("query", "")
            if not query:
                await websocket.send_text(json.dumps({
                    "type": "error",
                    "data": {"message": "Query is required"}
                }))
                continue
            
            # Process query and stream results
            try:
                async for event in search_service.process_query(query):
                    await websocket.send_text(json.dumps(event))
            except Exception as e:
                logger.error(f"Error processing WebSocket query: {e}")
                error_event = {
                    "type": "error",
                    "data": {"message": str(e)}
                }
                await websocket.send_text(json.dumps(error_event))
                
    except WebSocketDisconnect:
        websocket_manager.disconnect(websocket)
        logger.info("WebSocket client disconnected")
    except Exception as e:
        logger.error(f"WebSocket error: {e}")
        websocket_manager.disconnect(websocket)

if __name__ == "__main__":
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        log_level="info"
    )