import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'history_screen.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;

  ChatMessage({required this.text, required this.isUser, required this.time});
}

class ChatScreen extends StatefulWidget {
  final List<ScanHistory> history;

  const ChatScreen({super.key, required this.history});

  @override
  ChatScreenState createState() => ChatScreenState();
}

class ChatScreenState extends State<ChatScreen> {
  final List<ChatMessage> _messages = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  final stt.SpeechToText _speech = stt.SpeechToText();
final FlutterTts _tts = FlutterTts();
bool _isListening = false;
bool _voiceMode = false;
bool _hasSent = false;

  @override
  void initState() {
    super.initState();
    // Welcome message
    _messages.add(ChatMessage(
      text:
          "Hi! 👋 I'm your AI Diet Advisor. I can see your meal history and help you with nutrition advice. Ask me anything!",
      isUser: false,
      time: DateTime.now(),
    ));
  }

  String _buildContext() {
    if (widget.history.isEmpty) {
      return "The user has not logged any meals yet today.";
    }

    final now = DateTime.now();
    final todayMeals = widget.history
        .where((h) =>
            h.scannedAt.year == now.year &&
            h.scannedAt.month == now.month &&
            h.scannedAt.day == now.day)
        .toList();

    if (todayMeals.isEmpty) {
      return "The user has not logged any meals today. Total historical meals: ${widget.history.length}";
    }

    final totalCalories =
        todayMeals.fold(0, (sum, h) => sum + h.result.calories);
    final totalProtein =
        todayMeals.fold(0, (sum, h) => sum + (h.result.protein ?? 0));
    final totalCarbs =
        todayMeals.fold(0, (sum, h) => sum + (h.result.carbs ?? 0));
    final totalFats =
        todayMeals.fold(0, (sum, h) => sum + (h.result.fats ?? 0));

    String mealsText = todayMeals.map((h) {
      return "- ${h.result.foodName}: ${h.result.calories} kcal "
          "(Protein: ${h.result.protein ?? 0}g, Carbs: ${h.result.carbs ?? 0}g, "
          "Fats: ${h.result.fats ?? 0}g, Health Score: ${h.result.healthScore ?? 'N/A'}/10)";
    }).join('\n');

    return """
Today's meals logged by user:
$mealsText

Today's totals:
- Total Calories: $totalCalories kcal
- Total Protein: ${totalProtein}g
- Total Carbs: ${totalCarbs}g
- Total Fats: ${totalFats}g
- Number of meals: ${todayMeals.length}
- Recommended daily calories: 2000 kcal
- Remaining calories: ${2000 - totalCalories} kcal
""";
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: true,
        time: DateTime.now(),
      ));
      _isTyping = true;
    });

    _controller.clear();
    _scrollToBottom();

    try {
      final apiKey = dotenv.env['OPENROUTER_API_KEY'] ?? '';
      final context = _buildContext();

      final response = await http.post(
        Uri.parse('https://openrouter.ai/api/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
          'HTTP-Referer': 'https://foodsnap.app',
          'X-Title': 'FoodSnap',
        },
        body: jsonEncode({
          "model": "openrouter/free",
          "messages": [
            {
              "role": "system",
              "content": """You are a friendly AI diet advisor inside a calorie tracking app called FoodSnap.
You have access to the user's meal history for today. Be helpful, encouraging, and give specific advice based on their actual data.
Never refuse. Keep responses under 3 sentences with at most 2 emojis. Do NOT spam emojis or repeat them.

User's meal data:
$context"""
            },
            {
              "role": "user",
              "content": text,
            }
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final reply =
            data['choices'][0]['message']['content'] as String;

        setState(() {
          _isTyping = false;
          _messages.add(ChatMessage(
            text: reply,
            isUser: false,
            time: DateTime.now(),
          ));
        });
        _scrollToBottom();
        _speak(reply);
      } else {
        throw Exception('API error');
      }
    } catch (e) {
      setState(() {
        _isTyping = false;
        _messages.add(ChatMessage(
          text: "Sorry, I couldn't connect right now. Please try again!",
          isUser: false,
          time: DateTime.now(),
        ));
      });
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
  Future<void> _startListening() async {
    _hasSent = false;
  bool available = await _speech.initialize(
    onStatus: (status) {
      if (status == 'done' || status == 'notListening') {
        setState(() => _isListening = false);
      }
    },
    onError: (error) {
      setState(() => _isListening = false);
    },
  );

  if (available) {
    setState(() => _isListening = true);
    _speech.listen(
      onResult: (result) {
  setState(() {
    _controller.text = result.recognizedWords;
  });
  if (result.finalResult && !_hasSent) {
    _hasSent = true;
    setState(() => _isListening = false);
    final spokenText = _controller.text.trim();
    _controller.clear();
    if (spokenText.isNotEmpty) {
      _sendMessage(spokenText);
    }
  }
},
    );
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Microphone not available')),
    );
  }
}

void _stopListening() {
  _speech.stop();
  setState(() => _isListening = false);
}

Future<void> _speak(String text) async {
  if (_voiceMode) {
    await _tts.setLanguage("en-US");
    await _tts.setSpeechRate(0.5);
    await _tts.speak(text);
  }
}
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
  title: const Text(
    '🤖 AI Diet Advisor',
    style: TextStyle(fontWeight: FontWeight.bold),
  ),
  centerTitle: true,
  backgroundColor: Colors.green,
  foregroundColor: Colors.white,
  elevation: 0,
  actions: [
    IconButton(
      icon: Icon(_voiceMode ? Icons.volume_up : Icons.volume_off),
      tooltip: 'Toggle voice responses',
      onPressed: () {
        setState(() => _voiceMode = !_voiceMode);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_voiceMode
                ? '🔊 Voice responses ON'
                : '🔇 Voice responses OFF'),
            duration: const Duration(seconds: 1),
          ),
        );
      },
    ),
  ],
),
      body: Column(
        children: [
          // Quick suggestion chips
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _suggestionChip("Am I eating healthy?"),
                  _suggestionChip("Calories left today?"),
                  _suggestionChip("What to eat next?"),
                  _suggestionChip("Rate my diet today"),
                  _suggestionChip("Too much fat?"),
                ],
              ),
            ),
          ),

          // Messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _messages.length) {
                  return _typingIndicator();
                }
                return _messageBubble(_messages[index]);
              },
            ),
          ),

          // Input Box
          // Input Box
Container(
  padding: const EdgeInsets.all(12),
  color: Colors.white,
  child: Row(
    children: [
      Expanded(
        child: TextField(
          controller: _controller,
          decoration: InputDecoration(
            hintText: _isListening ? 'Listening...' : 'Ask about your diet...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: Colors.grey[100],
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 12),
          ),
          
        ),
      ),
      const SizedBox(width: 8),
      // Mic button
      CircleAvatar(
        backgroundColor: _isListening ? Colors.red : Colors.green[700],
        child: IconButton(
          icon: Icon(_isListening ? Icons.mic : Icons.mic_none,
              color: Colors.white),
          onPressed: _isListening ? _stopListening : _startListening,
        ),
      ),
      const SizedBox(width: 8),
      // Send button
      CircleAvatar(
        backgroundColor: Colors.green,
        child: IconButton(
          icon: const Icon(Icons.send, color: Colors.white),
          onPressed: () => _sendMessage(_controller.text),
        ),
      ),
    ],
  ),
),
        ],
      ),
    );
  }

  Widget _suggestionChip(String text) {
    return GestureDetector(
      onTap: () => _sendMessage(text),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.green[50],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.green[300]!),
        ),
        child: Text(text,
            style: TextStyle(color: Colors.green[700], fontSize: 12)),
      ),
    );
  }

  Widget _messageBubble(ChatMessage msg) {
    final isUser = msg.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isUser ? Colors.green : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))
          ],
        ),
        child: Text(
          msg.text,
          style: TextStyle(
            color: isUser ? Colors.white : Colors.black87,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _typingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 4)
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("AI is typing",
                style: TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(width: 8),
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.green[300],
              ),
            ),
          ],
        ),
      ),
    );
  }
}