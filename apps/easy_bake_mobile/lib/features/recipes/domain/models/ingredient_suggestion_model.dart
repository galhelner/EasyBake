class IngredientSuggestionModel {
  const IngredientSuggestionModel({
    required this.name,
    this.nameHe,
  });

  final String name;
  final String? nameHe;

  String localizedName(String languageCode) {
    if (languageCode == 'he' && nameHe != null && nameHe!.isNotEmpty) {
      return nameHe!;
    }
    return name.isNotEmpty ? name : (nameHe ?? '');
  }

  factory IngredientSuggestionModel.fromJson(Map<String, dynamic> json) {
    final rawNameHe = (json['nameHe'] as String?)?.trim();
    return IngredientSuggestionModel(
      name: (json['name'] as String? ?? '').trim(),
      nameHe: rawNameHe != null && rawNameHe.isNotEmpty ? rawNameHe : null,
    );
  }
}
