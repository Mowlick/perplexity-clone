import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';

class ChatWebService {
  static final ChatWebService _instance = ChatWebService._internal();
  factory ChatWebService() => _instance;
  ChatWebService._internal();

  WebSocketChannel? _channel;

  // Stream controllers for different data types
  final StreamController<Map<String, dynamic>> _contentController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _searchResultController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _stepsController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _sourcesController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _imagesController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _answerController =
      StreamController<Map<String, dynamic>>.broadcast();

  // Public streams
  Stream<Map<String, dynamic>> get contentStream => _contentController.stream;
  Stream<Map<String, dynamic>> get searchResultStream =>
      _searchResultController.stream;
  Stream<Map<String, dynamic>> get stepsStream => _stepsController.stream;
  Stream<Map<String, dynamic>> get sourcesStream => _sourcesController.stream;
  Stream<Map<String, dynamic>> get imagesStream => _imagesController.stream;
  Stream<Map<String, dynamic>> get answerStream => _answerController.stream;

  // WebSocket connection status
  bool get isConnected => _channel != null;

  // Connect to websocket
  Future<void> connect() async {
    try {
      // Replace with your server URL
      const serverUrl =
          'ws://localhost:8000/ws/chat'; // Change this to your server URL

      _channel = WebSocketChannel.connect(Uri.parse(serverUrl));

      // Listen to incoming messages
      _channel!.stream.listen(
        (data) {
          try {
            final Map<String, dynamic> message = jsonDecode(data);
            _handleMessage(message);
          } catch (e) {
            print('Error parsing message: $e');
          }
        },
        onError: (error) {
          print('WebSocket error: $error');
          _reconnect();
        },
        onDone: () {
          print('WebSocket connection closed');
          _channel = null;
        },
      );
    } catch (e) {
      print('Failed to connect to WebSocket: $e');
    }
  }

  // Handle incoming messages from server
  void _handleMessage(Map<String, dynamic> message) {
    final String messageType = message['type'] ?? '';

    switch (messageType) {
      case 'steps':
        // Send steps data to the stream
        _stepsController.add({'type': 'steps', 'data': message['data'] ?? {}});
        break;

      case 'sources':
        // Send sources data to the stream
        _sourcesController
            .add({'type': 'sources', 'data': message['data'] ?? {}});
        break;

      case 'images':
        // Send images data to the stream
        _imagesController
            .add({'type': 'images', 'data': message['data'] ?? {}});
        break;

      case 'answer':
        // Send answer data to the stream
        _answerController
            .add({'type': 'answer', 'data': message['data'] ?? {}});
        break;

      case 'search_results':
        // Send search results to the stream (legacy support)
        _searchResultController
            .add({'type': 'search_results', 'data': message['data'] ?? []});
        break;

      case 'content':
        // Send content chunks to the stream (legacy support)
        _contentController
            .add({'type': 'content', 'data': message['data'] ?? ''});
        break;

      case 'error':
        // Handle error messages
        print(
            'Server error: ${message['data']?['message'] ?? 'Unknown error'}');
        break;

      default:
        print('Unknown message type: $messageType');
    }
  }

  // Send query to server
  Future<void> sendQuery(String query) async {
    if (!isConnected) {
      await connect();
    }

    if (isConnected) {
      try {
        // Clear previous streams
        _contentController.add({'type': 'content', 'data': ''});
        _searchResultController.add({'type': 'search_results', 'data': []});
        _stepsController.add({'type': 'steps', 'data': {}});
        _sourcesController.add({'type': 'sources', 'data': {}});
        _imagesController.add({'type': 'images', 'data': {}});
        _answerController.add({'type': 'answer', 'data': {}});

        // Send query to server
        final message = {'query': query};
        _channel!.sink.add(jsonEncode(message));
      } catch (e) {
        print('Error sending query: $e');
      }
    }
  }

  // Reconnect logic
  Future<void> _reconnect() async {
    await Future.delayed(const Duration(seconds: 2));
    await connect();
  }

  // Close connection
  void dispose() {
    _channel?.sink.close();
    _contentController.close();
    _searchResultController.close();
    _stepsController.close();
    _sourcesController.close();
    _imagesController.close();
    _answerController.close();
  }

  // Reset streams (useful for new queries)
  void resetStreams() {
    _contentController.add({'type': 'content', 'data': ''});
    _searchResultController.add({'type': 'search_results', 'data': []});
    _stepsController.add({'type': 'steps', 'data': {}});
    _sourcesController.add({'type': 'sources', 'data': {}});
    _imagesController.add({'type': 'images', 'data': {}});
    _answerController.add({'type': 'answer', 'data': {}});
  }
}
