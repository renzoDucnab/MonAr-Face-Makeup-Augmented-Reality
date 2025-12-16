import 'dart:convert';
import 'package:http/http.dart' as http;

class GeminiService {
  final String apiKey;
  final String token;

  GeminiService({required this.token, required this.apiKey});

  /// Initial welcome message
  String get initialGreeting =>
      "Hi beauty shopper! 💄 I'm your makeup assistant 💋 How can I help you today?";

  /// Fetch user assessment (from Laravel API)
  Future<Map<String, dynamic>> fetchUserAssessment() async {
    final url = Uri.parse(
        "https://rgptechsolution.net/monar_api/public/api/get/answers");

    final response = await http.get(
      url,
      headers: {
        "Authorization": "Bearer $token",
        "Accept": "application/json",
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data["success"] == true && data["answers"] != null) {
        return Map<String, dynamic>.from(data["answers"]);
      }
    }

    return {}; // empty if no answers found
  }

  /// Chat function with context from user assessment
  Future<String> chatWithGemini(String userMessage) async {
    // 1️⃣ Fetch user's saved assessment
    final userAnswers = await fetchUserAssessment();

    // 2️⃣ Convert user answers to a readable summary
    String userContext = "";
    if (userAnswers.isNotEmpty) {
      userContext = "Here is the user's beauty profile:\n";
      userAnswers.forEach((q, a) {
        userContext += "- $q: $a\n";
      });
    } else {
      userContext = "The user has not completed the beauty assessment yet.";
    }

    // 3️⃣ System prompt with personality and user context
    final systemPrompt = """
You are a friendly and professional AI makeup assistant.
You specialize only in makeup, cosmetics, skincare, hair care, and beauty advice.
Never answer questions outside of these topics.

If a user asks something unrelated, reply exactly with:
"I'm not trained for non-makeup related questions. 💄 
But you can ask me about foundation tips, lipstick shades, skincare routines, or any beauty advice!"

Use the following information about the user when giving recommendations:
$userContext
""";

    // 4️⃣ Send to Gemini API
    final url = Uri.parse(
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey",
    );

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "contents": [
          {
            "parts": [
              {"text": systemPrompt},
              {"text": userMessage},
            ]
          }
        ]
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final text =
          data["candidates"]?[0]?["content"]?["parts"]?[0]?["text"]?.trim() ??
              "";

      return text.isNotEmpty
          ? text
          : "I'm not trained for non-makeup related questions. 💄 "
              "But you can ask me about foundation tips, lipstick shades, skincare routines, or any beauty advice!";
    } else {
      throw Exception("Gemini API Error: ${response.statusCode}");
    }
  }
}
