import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'calorie_result.dart';
import 'history_screen.dart';

class StorageService {
  static const String _historyKey = 'meal_history';

  // Save all history to phone storage
  static Future<void> saveHistory(List<ScanHistory> history) async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> jsonList = history.map((item) {
      return {
        'food_name': item.result.foodName,
        'calories': item.result.calories,
        'portion_size': item.result.portionSize,
        'notes': item.result.notes,
        'protein': item.result.protein,
        'carbs': item.result.carbs,
        'fats': item.result.fats,
        'fiber': item.result.fiber,
        'sugar': item.result.sugar,
        'health_score': item.result.healthScore,
        'health_reason': item.result.healthReason,
        'healthier_alternative': item.result.healthierAlternative,
        'meal_type': item.result.mealType,
        'allergens': item.result.allergens,
        'scanned_at': item.scannedAt.toIso8601String(),
      };
    }).toList();

    await prefs.setString(_historyKey, jsonEncode(jsonList));
  }

  // Load history from phone storage
  static Future<List<ScanHistory>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(_historyKey);

    if (jsonString == null) return [];

    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((item) {
        return ScanHistory(
          result: CalorieResult(
            foodName: item['food_name'] ?? 'Unknown',
            calories: item['calories'] ?? 0,
            portionSize: item['portion_size'],
            notes: item['notes'],
            protein: item['protein'],
            carbs: item['carbs'],
            fats: item['fats'],
            fiber: item['fiber'],
            sugar: item['sugar'],
            healthScore: item['health_score'],
            healthReason: item['health_reason'],
            healthierAlternative: item['healthier_alternative'],
            mealType: item['meal_type'],
            allergens: item['allergens'] != null
                ? List<String>.from(item['allergens'])
                : null,
          ),
          scannedAt: DateTime.parse(item['scanned_at']),
        );
      }).toList();
    } catch (e) {
      return [];
    }
  }

  // Clear all history
  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }
}