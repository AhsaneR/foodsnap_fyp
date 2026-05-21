class CalorieResult {
  final String foodName;
  final int calories;
  final String? portionSize;
  final String? notes;
  final int? protein;
  final int? carbs;
  final int? fats;
  final int? fiber;
  final int? sugar;
  final int? healthScore;
  final String? healthReason;
  final String? healthierAlternative;
  final String? mealType;
  final List<String>? allergens;

  CalorieResult({
    required this.foodName,
    required this.calories,
    this.portionSize,
    this.notes,
    this.protein,
    this.carbs,
    this.fats,
    this.fiber,
    this.sugar,
    this.healthScore,
    this.healthReason,
    this.healthierAlternative,
    this.mealType,
    this.allergens,
  });
}