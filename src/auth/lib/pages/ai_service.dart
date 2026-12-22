import 'package:google_generative_ai/google_generative_ai.dart';

class AiService {
  // Your working API Key
  static const String _apiKey = 'AIzaSyBVd0cxAn8kOFsD8txTm9v5kXOu7uThilg';

  // SIMULATED CR-02: Adapted external AI provider model ID, API version, and timeout standard
  static const String aiModelId = 'gemini-2.5-flash';
  static const String aiApiVersion = 'v2';
  static const Duration requestTimeout = Duration(seconds: 15);

  late final GenerativeModel _model;
  late final ChatSession _chat;
  bool _isInitialized = false;

  AiService() {
    _init();
  }

  void _init() {
    try {
      _model = GenerativeModel(
        model: 'gemini-flash-latest',
        apiKey: _apiKey,
      );
      _chat = _model.startChat();
      _isInitialized = true;
    } catch (e) {
      print("AI Init Error: $e");
    }
  }

  Future<String> sendMessage({
    required String message,
    bool isAdmin = false,
    bool confirmed = false,
  }) async {
    if (!_isInitialized) {
      return "Connecting to AI...";
    }

    try {
      String fullPrompt = message;

      if (_chat.history.isEmpty) {
        fullPrompt = """
You are a helpful customer service assistant for 'IzyGo', a smart minimart app.
Answer questions about groceries, stock, and the app.
Keep answers short and friendly.
User asked: $message
""";
      }

      final response = await _chat.sendMessage(Content.text(fullPrompt));
      return response.text ?? "I'm having trouble thinking right now.";

    } catch (e) {
      return "Error: $e";
    }
  }
}