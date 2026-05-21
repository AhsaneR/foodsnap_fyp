import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'calorie_result.dart';
import 'face_result.dart';

class ApiService {
  static Future<CalorieResult> analyzeFood(File imageFile) async {
    final apiKey = dotenv.env['OPENROUTER_API_KEY'] ?? '';

    final bytes = await imageFile.readAsBytes();
    final base64Image = base64Encode(bytes);
    final extension = imageFile.path.split('.').last.toLowerCase();
    final mediaType = extension == 'png' ? 'image/png' : 'image/jpeg';

    final body = jsonEncode({
      "model": "openrouter/auto",
      "messages": [
        {
          "role": "user",
          "content": [
            {
              "type": "image_url",
              "image_url": {"url": "data:$mediaType;base64,$base64Image"}
            },
            {
              "type": "text",
              "text": """Analyze this food image and respond ONLY in this exact JSON format, no other text:
{
  "food_name": "name of the food",
  "calories": estimated_calories_as_integer,
  "portion_size": "describe portion as it visually appears e.g. 1 plate, 1 bowl, 1 slice",
  "protein": estimated_protein_in_grams_as_integer,
  "carbs": estimated_carbs_in_grams_as_integer,
  "fats": estimated_fats_in_grams_as_integer,
  "fiber": estimated_fiber_in_grams_as_integer,
  "sugar": estimated_sugar_in_grams_as_integer,
  "health_score": a_score_from_1_to_10_as_integer,
  "health_reason": "one sentence explaining the health score",
  "healthier_alternative": "one suggestion for a healthier version of this meal",
  "meal_type": "Breakfast or Lunch or Dinner or Snack",
  "allergens": ["list", "of", "common", "allergens", "present"],
  "notes": "one short health tip about this food"
}
Rules:
- For plated meals use: 1 plate, half plate, large plate
- For bowls use: 1 bowl, small bowl, large bowl
- For sliced items use: 1 slice, 2 slices
- health_score: 1-3 is unhealthy, 4-6 is moderate, 7-10 is healthy
- allergens: only include from this list: gluten, dairy, nuts, eggs, soy, shellfish, fish
- If you cannot identify food, use food_name: "Unknown food", calories: 0
If you cannot identify food, use food_name: "Unknown food", calories: 0."""
            }
          ]
        }
      ]
    });

    final response = await http.post(
      Uri.parse('https://openrouter.ai/api/v1/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
        'HTTP-Referer': 'https://foodsnap.app',
        'X-Title': 'FoodSnap',
      },
      body: body,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final text =
          data['choices'][0]['message']['content'] as String;

      final cleaned = text
          .trim()
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final parsed = jsonDecode(cleaned);

      return CalorieResult(
        foodName: parsed['food_name'] ?? 'Unknown',
        calories: parsed['calories'] ?? 0,
        portionSize: parsed['portion_size'],
        notes: parsed['notes'],
        protein: parsed['protein'],
        carbs: parsed['carbs'],
        fats: parsed['fats'],
        fiber: parsed['fiber'],
        sugar: parsed['sugar'],
        healthScore: parsed['health_score'],
        healthReason: parsed['health_reason'],
        healthierAlternative: parsed['healthier_alternative'],
        mealType: parsed['meal_type'],
        allergens: parsed['allergens'] != null
            ? List<String>.from(parsed['allergens'])
            : null,
      );
    } else {
      throw Exception(
          'API error: ${response.statusCode} — ${response.body}');
    }
  }
static Future<FaceResult> analyzeFace(File imageFile) async {
  final apiKey = dotenv.env['OPENROUTER_API_KEY'] ?? '';

  final bytes = await imageFile.readAsBytes();
  final base64Image = base64Encode(bytes);
  final extension = imageFile.path.split('.').last.toLowerCase();
  final mediaType = extension == 'png' ? 'image/png' : 'image/jpeg';

  final body = jsonEncode({
    "model": "openrouter/auto",
    "messages": [
      {
        "role": "user",
        "content": [
          {
            "type": "image_url",
            "image_url": {"url": "data:$mediaType;base64,$base64Image"}
          },
          {
            "type": "text",
            "text": """You are a friendly wellness assistant (NOT a doctor). Look at this face photo and give a general, non-medical wellness impression based only on visible appearance. Respond ONLY in this exact JSON format, no other text:
{
  "overall_status": "one short phrase e.g. Looking Fresh, Slightly Tired, Needs Rest",
  "wellness_score": a_score_from_1_to_10_as_integer,
  "skin_condition": "brief observation about skin appearance",
  "eye_condition": "brief observation about eye area (e.g. dark circles, bright, alert)",
  "hydration_level": "Good, Moderate, or Low - based on skin appearance",
  "tiredness_level": "Low, Moderate, or High - based on eye area",
  "observations": ["2-3 short visible observations"],
  "suggestions": ["2-3 friendly general wellness tips like drink water, sleep more"]
}
Important: This is a general wellness impression only, NOT a medical diagnosis. Be positive and encouraging. If no face is clearly visible, set overall_status to "No face detected" and wellness_score to 0."""
          }
        ]
      }
    ]
  });

  final response = await http.post(
    Uri.parse('https://openrouter.ai/api/v1/chat/completions'),
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
      'HTTP-Referer': 'https://foodsnap.app',
      'X-Title': 'FoodSnap',
    },
    body: body,
  );

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    final text = data['choices'][0]['message']['content'] as String;

    final cleaned = text
        .trim()
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();
    final parsed = jsonDecode(cleaned);

    return FaceResult(
      overallStatus: parsed['overall_status'] ?? 'Unknown',
      wellnessScore: parsed['wellness_score'] ?? 0,
      skinCondition: parsed['skin_condition'],
      eyeCondition: parsed['eye_condition'],
      hydrationLevel: parsed['hydration_level'],
      tirednessLevel: parsed['tiredness_level'],
      observations: parsed['observations'] != null
          ? List<String>.from(parsed['observations'])
          : null,
      suggestions: parsed['suggestions'] != null
          ? List<String>.from(parsed['suggestions'])
          : null,
    );
  } else {
    throw Exception('API error: ${response.statusCode} — ${response.body}');
  }
}
}