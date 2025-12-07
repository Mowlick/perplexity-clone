#!/usr/bin/env python3
"""
Setup script for Perplexity Clone Backend
"""
import os
import sys
import subprocess
import shutil
from pathlib import Path

def create_directory_structure():
    """Create the project directory structure"""
    directories = [
        "config",
        "models", 
        "services",
        "middleware",
        "utils",
        "logs"
    ]
    
    for directory in directories:
        Path(directory).mkdir(exist_ok=True)
        # Create __init__.py files
        init_file = Path(directory) / "__init__.py"
        if not init_file.exists():
            init_file.touch()
    
    print("✅ Directory structure created")

def create_env_file():
    """Create .env file if it doesn't exist"""
    env_file = Path(".env")
    if not env_file.exists():
        env_content = """# API Keys
TAVILY_API_KEY=your_tavily_api_key_here
GEMINI_API_KEY=your_gemini_api_key_here

# Server Configuration  
DEBUG=true
LOG_LEVEL=INFO
HOST=0.0.0.0
PORT=8000

# Rate Limiting
RATE_LIMIT_REQUESTS=60
RATE_LIMIT_WINDOW=3600
"""
        env_file.write_text(env_content)
        print("✅ .env file created (please update with your API keys)")
    else:
        print("✅ .env file already exists")

def create_gitignore():
    """Create .gitignore file"""
    gitignore_content = """# Python
__pycache__/
*.py[cod]
*$py.class
*.so
.Python
build/
develop-eggs/
dist/
downloads/
eggs/
.eggs/
lib/
lib64/
parts/
sdist/
var/
wheels/
*.egg-info/
.installed.cfg
*.egg
MANIFEST

# Virtual Environment
venv/
env/
ENV/

# IDE
.vscode/
.idea/
*.swp
*.swo

# Environment Variables
.env
.env.local
.env.production

# Logs
logs/
*.log

# Docker
.dockerignore

# OS
.DS_Store
Thumbs.db

# Cache
.cache/
"""
    Path(".gitignore").write_text(gitignore_content)
    print("✅ .gitignore file created")

def create_readme():
    """Create README.md file"""
    readme_content = """# Perplexity Clone Backend

A FastAPI backend that replicates Perplexity AI functionality with real-time streaming, web search, and AI-powered answers.

## Features

- 🔍 Real-time web search using Tavily API
- 🤖 AI-powered answer generation with Google Gemini
- 📱 WebSocket support for real-time communication
- 🖼️ Image search and processing
- 📊 Source ranking and validation
- ⚡ Server-Sent Events for HTTP streaming
- 🚀 Docker containerization
- 🛡️ Rate limiting and security middleware

## Quick Start

1. **Clone and setup:**
   ```bash
   git clone <your-repo>
   cd perplexity-backend
   python setup.py
   ```

2. **Install dependencies:**
   ```bash
   pip install -r requirements.txt
   ```

3. **Configure environment:**
   - Update `.env` file with your API keys
   - Get Tavily API key from: https://tavily.com/
   - Get Gemini API key from: https://ai.google.dev/

4. **Run the server:**
   ```bash
   python main.py
   ```

5. **Test the API:**
   - Open http://localhost:8000 in your browser
   - Use http://localhost:8000/docs for interactive API documentation

## Docker Deployment

```bash
docker-compose up --build
```

## API Usage

### WebSocket Example
```javascript
const ws = new WebSocket('ws://localhost:8000/ws/chat');
ws.send(JSON.stringify({query: 'Who is Narendra Modi?'}));
```

### HTTP Example
```bash
curl -X POST "http://localhost:8000/api/query" \\
     -H "Content-Type: application/json" \\
     -d '{"question":"Who is Narendra Modi?"}'
```

## Architecture

The backend follows a modular architecture:
- **FastAPI** for the web framework
- **Tavily** for web search
- **Google Gemini** for AI generation
- **WebSockets** for real-time communication
- **Async/await** for concurrent processing

## License

MIT License
"""
    Path("README.md").write_text(readme_content)
    print("✅ README.md file created")

def install_dependencies():
    """Install Python dependencies"""
    try:
        subprocess.run([sys.executable, "-m", "pip", "install", "-r", "requirements.txt"], 
                      check=True, capture_output=True)
        print("✅ Dependencies installed successfully")
    except subprocess.CalledProcessError as e:
        print(f"❌ Failed to install dependencies: {e}")
        print("Please run: pip install -r requirements.txt")

def main():
    """Main setup function"""
    print("🚀 Setting up Perplexity Clone Backend...")
    print()
    
    # Create directory structure
    create_directory_structure()
    
    # Create configuration files
    create_env_file()
    create_gitignore()
    create_readme()
    
    # Install dependencies
    if "--install-deps" in sys.argv:
        install_dependencies()
    
    print()
    print("🎉 Setup complete!")
    print()
    print("Next steps:")
    print("1. Update .env file with your API keys")
    print("2. Run: pip install -r requirements.txt")
    print("3. Run: python main.py")
    print("4. Open: http://localhost:8000")

if __name__ == "__main__":
    main()