class IngredientSuggestionModel {
  const IngredientSuggestionModel({required this.name});

  final String name;

  factory IngredientSuggestionModel.fromJson(Map<String, dynamic> json) {
    return IngredientSuggestionModel(
      name: (json['name'] as String? ?? '').trim(),
    );
  }
}
