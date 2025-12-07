import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

class PerplexityService {
  static final PerplexityService _instance = PerplexityService._internal();
  factory PerplexityService() => _instance;
  PerplexityService._internal();

  WebSocketChannel? _channel;
  bool _useWebSocket = true;

  // Persistent data storage for tabs
  List<Map<String, dynamic>> _currentSources = [];
  List<Map<String, dynamic>> _currentImages = [];
  List<Map<String, dynamic>> _currentSteps = [];
  String _currentAnswer = "";
  Map<String, dynamic> _currentMetadata = {};
  bool _isCurrentlyStreaming = false;
  bool _isCurrentlyComplete = false;

  // Stream controllers for different data types
  final StreamController<Map<String, dynamic>> _stepsController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _sourcesController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _imagesController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<String> _answerTokenController =
      StreamController<String>.broadcast();
  final StreamController<Map<String, dynamic>> _answerCompleteController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<String> _errorController =
      StreamController<String>.broadcast();

  // Public streams
  Stream<Map<String, dynamic>> get stepsStream => _stepsController.stream;
  Stream<Map<String, dynamic>> get sourcesStream => _sourcesController.stream;
  Stream<Map<String, dynamic>> get imagesStream => _imagesController.stream;
  Stream<String> get answerTokenStream => _answerTokenController.stream;
  Stream<Map<String, dynamic>> get answerCompleteStream =>
      _answerCompleteController.stream;
  Stream<String> get errorStream => _errorController.stream;

  // Server URLs
  static const String _baseUrl = 'http://localhost:8000';
  static const String _wsUrl = 'ws://localhost:8000/ws/chat';

  // WebSocket connection status
  bool get isConnected => _channel != null;

  // Getters for current data (for immediate tab loading)
  List<Map<String, dynamic>> get currentSources => List.from(_currentSources);
  List<Map<String, dynamic>> get currentImages => List.from(_currentImages);
  List<Map<String, dynamic>> get currentSteps => List.from(_currentSteps);
  String get currentAnswer => _currentAnswer;
  Map<String, dynamic> get currentMetadata => Map.from(_currentMetadata);
  bool get isStreaming => _isCurrentlyStreaming;
  bool get isComplete => _isCurrentlyComplete;

  void resetForNewQuery() {
    _currentSources.clear();
    _currentImages.clear();
    _currentSteps.clear();
    _currentAnswer = "";
    _currentMetadata.clear();
    _isCurrentlyStreaming = false;
    _isCurrentlyComplete = false;

    // Emit empty states to reset UI
    _sourcesController.add({"sources": []});
    _imagesController.add({"images": []});
    _stepsController.add({"steps": []});
    _answerTokenController.add("");
    _answerCompleteController.add({});
  }

  // Connect to websocket
  Future<void> connect() async {
    if (!_useWebSocket) return;

    try {
      _channel = WebSocketChannel.connect(Uri.parse(_wsUrl));

      // Listen to incoming messages
      _channel!.stream.listen(
        (data) {
          try {
            final Map<String, dynamic> message = jsonDecode(data);
            _handleMessage(message);
          } catch (e) {
            print('Error parsing WebSocket message: $e');
          }
        },
        onError: (error) {
          print('WebSocket error: $error');
          _errorController.add('WebSocket error: $error');
          // Fall back to HTTP if WebSocket fails
          _useWebSocket = false;
          _channel = null;
        },
        onDone: () {
          print('WebSocket connection closed');
          _channel = null;
        },
      );
    } catch (e) {
      print('Failed to connect to WebSocket: $e');
      _errorController.add('Failed to connect to WebSocket: $e');
      // Fall back to HTTP if WebSocket fails
      _useWebSocket = false;
    }
  }

  // Send query using the best available method (WebSocket preferred)
  Future<void> sendQuery(String query) async {
    try {
      // Reset for new query
      resetForNewQuery();
      // Reset only the streaming state, not the data
      _resetStreamingState();

      if (_useWebSocket) {
        if (!isConnected) {
          await connect();
        }

        if (isConnected) {
          // Send query via WebSocket
          final message = {'query': query};
          _channel!.sink.add(jsonEncode(message));
          return;
        } else {
          // WebSocket failed, fall back to HTTP
          _useWebSocket = false;
        }
      }

      // Fall back to HTTP/SSE if WebSocket is not available
      await _sendQueryHttp(query);
    } catch (e) {
      _errorController.add('Connection error: $e');
    }
  }

  // HTTP/SSE implementation as fallback
  Future<void> _sendQueryHttp(String query) async {
    try {
      // Make POST request to /api/query endpoint
      final response = await http.post(
        Uri.parse('$_baseUrl/api/query'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'text/event-stream',
        },
        body: jsonEncode({'question': query}),
      );

      if (response.statusCode == 200) {
        // Parse Server-Sent Events
        await _parseServerSentEvents(response.body);
      } else {
        _errorController.add('Server error: ${response.statusCode}');
      }
    } catch (e) {
      _errorController.add('HTTP connection error: $e');
    }
  }

  // Parse Server-Sent Events from HTTP response
  Future<void> _parseServerSentEvents(String responseBody) async {
    final lines = responseBody.split('\n');

    for (String line in lines) {
      if (line.startsWith('data: ')) {
        try {
          final jsonData = line.substring(6); // Remove 'data: ' prefix
          final Map<String, dynamic> message = jsonDecode(jsonData);
          _handleMessage(message);
        } catch (e) {
          print('Error parsing SSE data: $e');
        }
      }
    }
  }

  // Handle incoming messages from server (both WebSocket and HTTP)
  void _handleMessage(Map<String, dynamic> message) {
    final String messageType = message['type'] ?? '';

    switch (messageType) {
      case 'steps':
        final stepData = message['data'] ?? {};
        final steps = stepData['steps'] as List<dynamic>? ?? [];

        // Update current steps
        _currentSteps = List<Map<String, dynamic>>.from(steps);
        _stepsController.add({"steps": _currentSteps});
        break;

      case 'sources':
        final sourceData = message['data'] ?? {};
        final sources = sourceData['sources'] as List<dynamic>? ?? [];

        // Update current sources (don't overwrite, merge new sources)
        if (sources.isNotEmpty) {
          _currentSources = List<Map<String, dynamic>>.from(sources);
          _sourcesController.add({"sources": _currentSources});
        }
        break;

      case 'images':
        final imageData = message['data'] ?? {};
        final images = imageData['images'] as List<dynamic>? ?? [];

        // Update current images (don't overwrite, merge new images)
        if (images.isNotEmpty) {
          _currentImages = List<Map<String, dynamic>>.from(images);
          _imagesController.add({"images": _currentImages});
        }
        break;

      case 'answer_token':
        final token = message['data']?['token'] ?? '';
        if (token.isNotEmpty) {
          _currentAnswer += token;
          _isCurrentlyStreaming = true;
          _answerTokenController.add(token);
        }
        break;

      case 'answer_complete':
        final completionData = message['data'] ?? {};
        _currentMetadata = Map<String, dynamic>.from(completionData);
        _isCurrentlyStreaming = false;
        _isCurrentlyComplete = true;
        _answerCompleteController.add(_currentMetadata);
        break;

      case 'answer': // WebSocket format
        final answer = message['data'] ?? '';
        // For WebSocket, we might get the full answer at once
        if (answer.isNotEmpty) {
          _currentAnswer = answer;
          _answerTokenController.add(answer);
          _isCurrentlyComplete = true;
          _answerCompleteController.add({'final_answer': answer});
        }
        break;

      case 'error':
        final errorMessage = message['data']?['message'] ?? 'Unknown error';
        _errorController.add(errorMessage);
        break;

      default:
        print('Unknown message type: $messageType');
    }
  }

  // Reset only streaming state, preserve data
  void _resetStreamingState() {
    _currentAnswer = "";
    _isCurrentlyStreaming = false;
    _isCurrentlyComplete = false;

    // Don't clear the data arrays - keep them for tab persistence
    // Only reset if starting a completely new query

    // Emit current state to ensure tabs show existing data
    if (_currentSources.isNotEmpty) {
      _sourcesController.add({"sources": _currentSources});
    }
    if (_currentImages.isNotEmpty) {
      _imagesController.add({"images": _currentImages});
    }
    if (_currentSteps.isNotEmpty) {
      _stepsController.add({"steps": _currentSteps});
    }
  }

  // Method to clear all data (for new search)
  void clearAllData() {
    _currentSources.clear();
    _currentImages.clear();
    _currentSteps.clear();
    _currentAnswer = "";
    _currentMetadata.clear();
    _isCurrentlyStreaming = false;
    _isCurrentlyComplete = false;

    // Emit empty states
    _sourcesController.add({"sources": []});
    _imagesController.add({"images": []});
    _stepsController.add({"steps": []});
  }

  // Get current data for a specific tab (useful for tab switching)
  Map<String, dynamic> getCurrentTabData(String tabType) {
    switch (tabType) {
      case 'sources':
        return {"sources": _currentSources};
      case 'images':
        return {"images": _currentImages};
      case 'steps':
        return {"steps": _currentSteps};
      case 'answer':
        return {
          "answer": _currentAnswer,
          "metadata": _currentMetadata,
          "isStreaming": _isCurrentlyStreaming,
          "isComplete": _isCurrentlyComplete,
        };
      default:
        return {};
    }
  }

  // Force refresh current data to all streams (useful when switching tabs)
  void refreshCurrentData() {
    if (_currentSources.isNotEmpty) {
      _sourcesController.add({"sources": _currentSources});
    }
    if (_currentImages.isNotEmpty) {
      _imagesController.add({"images": _currentImages});
    }
    if (_currentSteps.isNotEmpty) {
      _stepsController.add({"steps": _currentSteps});
    }
  }

  // Reconnect logic for WebSocket
  Future<void> _reconnect() async {
    await Future.delayed(const Duration(seconds: 2));
    await connect();
  }

  // Close connections and dispose all controllers
  void dispose() {
    _channel?.sink.close();
    _channel = null;
    _stepsController.close();
    _sourcesController.close();
    _imagesController.close();
    _answerTokenController.close();
    _answerCompleteController.close();
    _errorController.close();
  }

  // Enable/disable WebSocket usage
  void setUseWebSocket(bool useWebSocket) {
    _useWebSocket = useWebSocket;
    if (!useWebSocket && _channel != null) {
      _channel?.sink.close();
      _channel = null;
    }
  }
}
