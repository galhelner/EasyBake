class RecipeModel {
  final String? id;
  final String title;
  final List<String> ingredients;
  final Map<String, String> ingredientAmounts;
  final Map<String, String> ingredientNamesHe;
  final List<String> instructions;
  final int healthScore;
  final String? imageUrl;
  final String? authorId;
  final String? folderId;
  final String? recipeBy;

  RecipeModel({
    this.id,
    required this.title,
    required this.ingredients,
    Map<String, String>? ingredientAmounts,
    Map<String, String>? ingredientNamesHe,
    required this.instructions,
    required this.healthScore,
    this.imageUrl,
    this.authorId,
    this.folderId,
    this.recipeBy,
  }) : ingredientAmounts = ingredientAmounts ?? const {},
       ingredientNamesHe = ingredientNamesHe ?? const {};

  String localizedIngredientName(String name, String languageCode) {
    if (languageCode == 'he') {
      final he = ingredientNamesHe[name];
      if (he != null && he.isNotEmpty) {
        return he;
      }
    }
    return name;
  }

  Map<String, String> localizedIngredientAmounts(String languageCode) {
    if (ingredientAmounts.isEmpty) {
      return const {};
    }
    final result = <String, String>{};
    for (final entry in ingredientAmounts.entries) {
      result[localizedIngredientName(entry.key, languageCode)] = entry.value;
    }
    return result;
  }

  factory RecipeModel.fromJson(Map<String, dynamic> json) {
    final instructionsValue = json['instructions'];
    final instructionsList = _parseInstructions(instructionsValue);

    final ingredientsValue = json['ingredients'];
    final ingredientsList = _parseIngredients(ingredientsValue);
    final ingredientAmounts = _parseIngredientAmounts(ingredientsValue);
    final ingredientNamesHe = _parseIngredientNamesHe(ingredientsValue);

    return RecipeModel(
      id: json['id'] as String?,
      title: json['title'] as String? ?? 'New Recipe',
      ingredients: ingredientsList,
      ingredientAmounts: ingredientAmounts,
      ingredientNamesHe: ingredientNamesHe,
      instructions: instructionsList,
      healthScore:
          (json['healthScore'] as int?) ?? (json['health_score'] as int?) ?? 5,
      imageUrl: json['imageUrl'] as String?,
      authorId: json['authorId'] as String?,
      folderId: json['folderId'] as String?,
      recipeBy: json['recipeBy'] as String? ?? json['recipe_by'] as String?,
    );
  }

  static List<String> _parseInstructions(dynamic value) {
    if (value is String) {
      return value
          .split(RegExp(r"\r?\n"))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }

    if (value is List) {
      return value
          .map((item) => item.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }

    return [];
  }

  static List<String> _parseIngredients(dynamic value) {
    if (value is! List) {
      return [];
    }

    return value
        .map((item) {
          if (item is Map<String, dynamic>) {
            final name = item['name'];
            return name?.toString();
          }
          return item?.toString();
        })
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  static Map<String, String> _parseIngredientAmounts(dynamic value) {
    if (value is! List) {
      return const {};
    }

    final result = <String, String>{};
    for (final item in value) {
      if (item is Map<String, dynamic>) {
        final rawName = item['name']?.toString().trim() ?? '';
        final rawAmount = item['amount']?.toString().trim() ?? '';
        if (rawName.isEmpty || rawAmount.isEmpty) {
          continue;
        }
        result[rawName] = rawAmount;
      }
    }

    return result;
  }

  static Map<String, String> _parseIngredientNamesHe(dynamic value) {
    if (value is! List) {
      return const {};
    }

    final result = <String, String>{};
    for (final item in value) {
      if (item is Map<String, dynamic>) {
        final rawName = item['name']?.toString().trim() ?? '';
        final rawNameHe = item['nameHe']?.toString().trim() ?? '';
        if (rawName.isEmpty || rawNameHe.isEmpty) {
          continue;
        }
        result[rawName] = rawNameHe;
      }
    }

    return result;
  }

  Map<String, dynamic> toCreateJson({bool includeHealthScore = false}) {
    final payloadIngredients = ingredients.map((name) {
      final normalizedName = name.trim();
      final rawAmount = ingredientAmounts[normalizedName];
      final amount = rawAmount?.trim();

      return {
        'name': normalizedName,
        if (amount != null && amount.isNotEmpty) 'amount': amount,
      };
    }).toList();

    return {
      'title': title,
      'instructions': instructions,
      'ingredients': payloadIngredients,
      if (includeHealthScore) 'healthScore': healthScore.clamp(0, 100),
      if (folderId != null) 'folderId': folderId,
      if (recipeBy != null) 'recipeBy': recipeBy,
    };
  }

  RecipeModel copyWith({
    String? id,
    bool clearId = false,
    String? folderId,
    bool clearFolderId = false,
  }) {
    return RecipeModel(
      id: clearId ? null : (id ?? this.id),
      title: title,
      ingredients: ingredients,
      ingredientAmounts: ingredientAmounts,
      ingredientNamesHe: ingredientNamesHe,
      instructions: instructions,
      healthScore: healthScore,
      imageUrl: imageUrl,
      authorId: authorId,
      folderId: clearFolderId ? null : (folderId ?? this.folderId),
      recipeBy: recipeBy,
    );
  }
}
