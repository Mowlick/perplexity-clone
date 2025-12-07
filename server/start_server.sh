#!/bin/bash

# Perplexity Clone Backend Startup Script

echo "🚀 Starting Perplexity Clone Backend..."

# Check if .env file exists
if [ ! -f ".env" ]; then
    echo "❌ .env file not found!"
    echo "Creating sample .env file..."
    cat > .env << EOL
# API Keys
TAVILY_API_KEY=your_tavily_api_key_here
GEMINI_API_KEY=your_gemini_api_key_here

# Server Configuration
DEBUG=true
LOG_LEVEL=INFO
HOST=0.0.0.0
PORT=8000
EOL
    echo "✅ Sample .env file created. Please update it with your API keys."
    exit 1
fi

# Check if virtual environment exists
if [ ! -d "venv" ]; then
    echo "📦 Creating virtual environment..."
    python3 -m venv venv
fi

# Activate virtual environment
echo "🔄 Activating virtual environment..."
source venv/bin/activate

# Install dependencies
echo "📥 Installing dependencies..."
pip install -r requirements.txt

# Create necessary directories
mkdir -p logs
mkdir -p config
mkdir -p models
mkdir -p services
mkdir -p middleware
mkdir -p utils

# Create __init__.py files if they don't exist
touch config/__init__.py
touch models/__init__.py
touch services/__init__.py
touch middleware/__init__.py
touch utils/__init__.py

# Check API keys
source .env
if [[ "$TAVILY_API_KEY" == "your_tavily_api_key_here" ]] || [[ "$GEMINI_API_KEY" == "your_gemini_api_key_here" ]]; then
    echo "❌ Please update your API keys in the .env file"
    echo "TAVILY_API_KEY: Get from https://tavily.com/"
    echo "GEMINI_API_KEY: Get from https://ai.google.dev/"
    exit 1
fi

echo "✅ Environment setup complete"
echo ""
echo "🌐 Starting development server..."
echo "📍 Server URL: http://localhost:8000"
echo "📚 API Docs: http://localhost:8000/docs"
echo "🔌 WebSocket: ws://localhost:8000/ws/chat"
echo ""
echo "Press Ctrl+C to stop the server"
echo "----------------------------------------"

# Start the server
python main.py