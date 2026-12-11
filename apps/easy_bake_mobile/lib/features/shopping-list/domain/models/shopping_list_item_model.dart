class ShoppingListIngredientModel {
  const ShoppingListIngredientModel({
    required this.id,
    required this.name,
    this.nameHe,
  });

  final String id;
  final String name;
  final String? nameHe;

  String localizedName(String languageCode) {
    if (languageCode == 'he' && nameHe != null && nameHe!.isNotEmpty) {
      return nameHe!;
    }
    return name.isNotEmpty ? name : (nameHe ?? '');
  }

  factory ShoppingListIngredientModel.fromJson(Map<String, dynamic> json) {
    final rawNameHe = (json['nameHe'] as String?)?.trim();
    return ShoppingListIngredientModel(
      id: (json['id'] as String? ?? '').trim(),
      name: (json['name'] as String? ?? '').trim(),
      nameHe: rawNameHe != null && rawNameHe.isNotEmpty ? rawNameHe : null,
    );
  }
}

class ShoppingListItemModel {
  const ShoppingListItemModel({
    required this.id,
    required this.checked,
    required this.ingredient,
    this.amount,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final bool checked;
  final ShoppingListIngredientModel ingredient;
  final String? amount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ShoppingListItemModel.fromJson(Map<String, dynamic> json) {
    final ingredientJson = json['ingredient'];
    final ingredient = ingredientJson is Map<String, dynamic>
        ? ShoppingListIngredientModel.fromJson(ingredientJson)
        : const ShoppingListIngredientModel(id: '', name: '');

    return ShoppingListItemModel(
      id: (json['id'] as String? ?? '').trim(),
      checked: json['checked'] as bool? ?? false,
      amount: json['amount'] as String?,
      ingredient: ingredient,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
    );
  }

  ShoppingListItemModel copyWith({
    String? id,
    bool? checked,
    ShoppingListIngredientModel? ingredient,
    String? amount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ShoppingListItemModel(
      id: id ?? this.id,
      checked: checked ?? this.checked,
      ingredient: ingredient ?? this.ingredient,
      amount: amount ?? this.amount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
