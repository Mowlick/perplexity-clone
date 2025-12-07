# Perplexity Clone Backend

A high-performance FastAPI backend that replicates Perplexity AI functionality with real-time streaming, web search, AI-powered answers, and comprehensive source analysis.

## Features

- **Real-time Streaming**: WebSocket and Server-Sent Events support
- **Web Search**: Powered by Tavily API for comprehensive web results
- **AI Generation**: Google Gemini for intelligent answer synthesis
- **Image Search**: Multi-strategy image discovery and processing
- **Source Ranking**: Intelligent source credibility and relevance scoring
- **Caching**: In-memory caching for improved performance
- **Security**: Rate limiting, CORS, and security headers
- **Monitoring**: Comprehensive logging and error handling

## Quick Start

### 1. Clone and Setup

```bash
git clone <your-repo-url>
cd perplexity-backend
```

### 2. Environment Setup

Create a `.env` file with your API keys:

```env
# Required API Keys
TAVILY_API_KEY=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
GEMINI_API_KEY=AIzaSyDnudwtMXNcFiVOSwDhKX7NUbObqQirDHU

# Optional Configuration
DEBUG=true
LOG_LEVEL=INFO
```

### 3. Install Dependencies

```bash
# Using pip
pip install -r requirements.txt

# Or using virtual environment (recommended)
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
pip install -r requirements.txt
```

### 4. Run the Server

```bash
# Method 1: Direct execution
python main.py

# Method 2: Using the run script
python run.py

# Method 3: Using uvicorn directly
uvicorn main:app --host 0.0.0.0 --port 8000 --reload

# Method 4: Using the startup script (Linux/Mac)
chmod +x start_server.sh
./start_server.sh
```

### 5. Docker Deployment

```bash
# Build and run with Docker Compose
docker-compose up --build

# Or build manually
docker build -t perplexity-backend .
docker run -p 8000:8000 --env-file .env perplexity-backend
```

## API Usage

### HTTP Streaming Endpoint

```bash
curl -X POST "http://localhost:8000/api/query" \
     -H "Content-Type: application/json" \
     -H "Accept: text/event-stream" \
     -d '{"question":"Who is Narendra Modi?"}'
```

### WebSocket Connection

```javascript
const ws = new WebSocket('ws://localhost:8000/ws/chat');

ws.onopen = () => {
    ws.send(JSON.stringify({query: 'Who is Narendra Modi?'}));
};

ws.onmessage = (event) => {
    const data = JSON.parse(event.data);
    console.log('Received:', data.type, data.data);
};
```

## Response Format

The backend streams responses in the following format:

### Steps Updates
```json
{
    "type": "steps",
    "data": {
        "steps": [
            {
                "id": "search",
                "status": "processing",
                "description": "Searching the web...",
                "progress": 50
            }
        ]
    }
}
```

### Sources
```json
{
    "type": "sources", 
    "data": {
        "sources": [
            {
                "title": "Source Title",
                "url": "https://example.com",
                "domain": "example.com",
                "snippet": "Brief excerpt...",
                "icon": "E"
            }
        ]
    }
}
```

### Images
```json
{
    "type": "images",
    "data": {
        "images": [
            {
                "url": "https://example.com/image.jpg",
                "title": "Image Title", 
                "source": "example.com"
            }
        ]
    }
}
```

### Answer Tokens (Streaming)
```json
{
    "type": "answer_token",
    "data": {"token": "word "}
}
```

### Completion
```json
{
    "type": "answer_complete",
    "data": {
        "related_questions": ["Question 1?", "Question 2?"],
        "total_sources": 9,
        "total_images": 6
    }
}
```

## Testing

Run the comprehensive test suite:

```bash
# Make sure server is running first
python main.py

# In another terminal
python test_backend.py
```

## Project Structure

```
perplexity-backend/
├── main.py                          # FastAPI application entry point
├── requirements.txt                 # Python dependencies
├── Dockerfile                      # Container configuration
├── docker-compose.yml             # Docker Compose setup
├── setup.py                       # Project setup script
├── run.py                         # Development server runner
├── test_backend.py                # Comprehensive test suite
├── start_server.sh                # Bash startup script
├── .env                          # Environment variables
│
├── config/
│   ├── settings.py               # Application settings
│   └── production.py             # Production configuration
│
├── models/
│   └── query_models.py           # Pydantic models
│
├── services/
│   ├── search_service.py         # Basic search service
│   ├── enhanced_search_service.py # Enhanced search with caching
│   └── websocket_manager.py      # WebSocket management
│
├── middleware/
│   └── request_middleware.py     # Custom middleware
│
├── utils/
│   └── helpers.py               # Utility functions
│
└── logs/                        # Application logs
```

## Performance Considerations

- **Caching**: Search results are cached for 1 hour to improve response times
- **Parallel Processing**: Image search and source processing run concurrently
- **Connection Pooling**: HTTP session reuse for external API calls
- **Rate Limiting**: Built-in rate limiting to prevent abuse
- **Streaming**: Real-time token streaming for immediate user feedback

## Error Handling

The backend includes comprehensive error handling:
- API failures fall back gracefully
- WebSocket disconnections are handled cleanly
- Invalid queries return helpful error messages
- All errors are logged for debugging

## Security Features

- CORS middleware for cross-origin requests
- Rate limiting to prevent abuse
- Security headers for enhanced protection
- Input validation and sanitization
- Request logging for monitoring

## Monitoring

- Health check endpoint: `/health`
- Status endpoint: `/api/status`
- Comprehensive logging to files
- Error tracking and reporting

## Frontend Integration

This backend is specifically designed to work with your Flutter frontend. The response format matches exactly what your Dart `PerplexityService` expects:

- Sources are returned in the expected format for your source cards
- Images include all metadata needed for your image carousel
- Steps provide real-time progress updates
- Answer tokens stream smoothly for live typing effect

## Deployment

### Development
```bash
python run.py
```

### Production
```bash
# Using Docker (recommended)
docker-compose up -d

# Or with gunicorn
pip install gunicorn
gunicorn main:app -w 4 -k uvicorn.workers.UvicornWorker --bind 0.0.0.0:8000
```

## Troubleshooting

### Common Issues

1. **API Keys Not Working**
   - Verify your `.env` file has the correct keys
   - Check that the keys have proper permissions

2. **Server Won't Start**
   - Check if port 8000 is already in use
   - Verify all dependencies are installed

3. **No Search Results**
   - Verify your Tavily API key is valid
   - Check your internet connection

4. **WebSocket Connection Fails**
   - Ensure CORS is properly configured
   - Check for firewall blocking WebSocket connections

### Getting API Keys

1. **Tavily API**: Visit https://tavily.com/ and sign up for an API key
2. **Gemini API**: Visit https://ai.google.dev/ and get your API key

## Support

For issues and questions:
- Check the logs in the `logs/` directory
- Run the test suite: `python test_backend.py`
- Review the API documentation at `/docs` when server is running