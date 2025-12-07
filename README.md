# Perplexity AI Clone

A complete Perplexity AI clone built with Flutter frontend and Python FastAPI backend, featuring real-time streaming responses and web search integration.

## 📸 Screenshots

### 🖥️ Main Interface  
The main interface provides a clean, distraction-free layout inspired by Perplexity AI.  
It features a centered search bar, animated prompts, and a fully responsive dark UI designed  
for mobile, tablet, and desktop. The design focuses on clarity, simplicity, and fast access  
to AI-powered search.

![Main Interface](assets/screenshots/interface.png)

---

### 🔎 Search Results  
The search results screen displays the complete real-time response experience:  
streamed answers, automatically discovered images, ranked sources with snippets,  
and step-by-step processing. Each response is organized into separate tabs  
(Answer, Images, Sources, Steps) for easy navigation and a smooth, intuitive flow.

![Search Results](assets/screenshots/search.png)




## Features

- **Real-time Streaming**: Token-by-token AI response streaming just like Perplexity
- **Web Search Integration**: Powered by Tavily API for comprehensive web search
- **Multiple Response Tabs**: Answer, Images, Sources, and Steps tabs
- **Dark Mode UI**: Exact Perplexity-style dark theme
- **Image Search**: Automatic image discovery and display
- **Source Citations**: Clickable sources with favicons and snippets
- **Step-by-step Processing**: Visual progress indicators for each processing step
- **Follow-up Questions**: Related questions and follow-up input
- **Responsive Design**: Works on mobile, tablet, and desktop

## Architecture

### Backend (Python FastAPI)
- **Streaming API**: Server-Sent Events for real-time token streaming
- **Web Search**: Tavily API integration for comprehensive search results
- **AI Integration**: Google Gemini for intelligent responses
- **Image Search**: Automatic image discovery and processing
- **Source Processing**: Intelligent source sorting and relevance scoring

### Frontend (Flutter)
- **Streaming UI**: Real-time token display with smooth animations
- **Tab Navigation**: Answer, Images, Sources, and Steps tabs
- **Dark Theme**: Exact Perplexity color scheme and styling
- **Responsive Layout**: Adaptive design for all screen sizes
- **Interactive Elements**: Clickable sources, images, and follow-up questions

## Setup Instructions

### Prerequisites

- Python 3.8+
- Flutter 3.6+
- API Keys:
  - [Tavily API Key](https://tavily.com/) (for web search)
  - [Google Gemini API Key](https://makersuite.google.com/app/apikey) (for AI responses)

### Backend Setup

1. **Navigate to server directory**:
   ```bash
   cd server
   ```

2. **Create virtual environment**:
   ```bash
   python -m venv venv
   source venv/bin/activate  # On Windows: venv\Scripts\activate
   ```

3. **Install dependencies**:
   ```bash
   pip install -r requirements.txt
   ```

4. **Set up environment variables**:
   ```bash
   cp env_example.txt .env
   ```
   
   Edit `.env` file and add your API keys:
   ```
   TAVILY_API_KEY=your_tavily_api_key_here
   GEMINI_API_KEY=your_gemini_api_key_here
   ```

5. **Start the server**:
   ```bash
   python main.py
   ```
   
   The server will start on `http://localhost:8000`

### Frontend Setup

1. **Navigate to project root**:
   ```bash
   cd ..
   ```

2. **Install Flutter dependencies**:
   ```bash
   flutter pub get
   ```

3. **Update server URL** (if needed):
   Edit `lib/services/perplexity_service.dart` and update the `_baseUrl` if your backend is running on a different host/port.

4. **Run the app**:
   ```bash
   flutter run
   ```

## API Endpoints

### POST /api/query
Streams AI response with search results, images, and sources.

**Request**:
```json
{
  "question": "Who is Narendra Modi?"
}
```

**Response** (Server-Sent Events):
```
data: {"type": "steps", "data": {"steps": [...]}}
data: {"type": "sources", "data": {"sources": [...], "count": 9}}
data: {"type": "images", "data": {"images": [...], "count": 6}}
data: {"type": "answer_token", "data": {"token": "Narendra"}}
data: {"type": "answer_token", "data": {"token": " Modi"}}
...
data: {"type": "answer_complete", "data": {"sources_count": 9, "related_questions": [...]}}
```

### WebSocket /ws/chat
Alternative WebSocket endpoint for real-time communication.

## Project Structure

```
perplexity/
├── lib/
│   ├── main.dart                 # App entry point
│   ├── dashboard.dart            # Main dashboard
│   ├── pages/
│   │   ├── chatpage.dart         # Main chat interface
│   │   └── sidebar.dart          # Navigation sidebar
│   ├── services/
│   │   └── perplexity_service.dart # API service
│   ├── widgets/
│   │   ├── streaming_answer_section.dart
│   │   ├── streaming_sources_section.dart
│   │   ├── streaming_images_section.dart
│   │   └── streaming_steps_section.dart
│   └── theme/
│       └── appcolors.dart        # Color definitions
├── server/
│   ├── main.py                   # FastAPI server
│   ├── config.py                 # Configuration
│   ├── services/
│   │   ├── llm_service.py        # AI service
│   │   ├── search_service.py     # Web search
│   │   ├── image_service.py      # Image search
│   │   └── steps_service.py      # Processing steps
│   └── pydantic_models/
│       └── chat_body.py          # Data models
└── README.md
```

## Features in Detail

### Real-time Streaming
- Token-by-token response streaming
- Smooth typing animation
- Progress indicators for each processing step

### Web Search Integration
- Comprehensive web search using Tavily API
- Intelligent source sorting and relevance scoring
- Automatic content extraction and summarization

### Image Discovery
- Automatic image search for queries
- Multiple image sources and formats
- Responsive image grid layout

### Source Citations
- Clickable source cards with favicons
- Domain-specific color coding
- Snippet previews and full URLs

### Step-by-step Processing
- Visual progress indicators
- Real-time status updates
- Error handling and recovery

## Customization

### Adding New AI Providers
Edit `server/services/llm_service.py` to add support for other AI providers like OpenAI, Anthropic Claude, etc.

### Customizing Search Sources
Modify `server/services/search_service.py` to add custom search domains or filters.

### UI Theming
Update `lib/theme/appcolors.dart` to customize colors and styling.

## Troubleshooting

### Common Issues

1. **API Key Errors**: Ensure all API keys are correctly set in the `.env` file
2. **Connection Issues**: Check that the backend server is running on the correct port
3. **Flutter Dependencies**: Run `flutter pub get` to ensure all dependencies are installed
4. **Python Dependencies**: Ensure all Python packages are installed in the virtual environment

### Debug Mode
- Backend: Add `debug=True` to the uvicorn.run() call in `main.py`
- Frontend: Use `flutter run --debug` for detailed logging

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is for educational purposes. Please respect the terms of service of the APIs used (Tavily, Google Gemini, etc.).

## Acknowledgments

- Inspired by Perplexity AI's design and functionality
- Built with Flutter and FastAPI
- Powered by Tavily for web search and Google Gemini for AI responses

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
