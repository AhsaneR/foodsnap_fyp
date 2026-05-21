class FaceResult {
  final String overallStatus;
  final int wellnessScore;
  final String? skinCondition;
  final String? eyeCondition;
  final String? hydrationLevel;
  final String? tirednessLevel;
  final List<String>? observations;
  final List<String>? suggestions;

  FaceResult({
    required this.overallStatus,
    required this.wellnessScore,
    this.skinCondition,
    this.eyeCondition,
    this.hydrationLevel,
    this.tirednessLevel,
    this.observations,
    this.suggestions,
  });
}