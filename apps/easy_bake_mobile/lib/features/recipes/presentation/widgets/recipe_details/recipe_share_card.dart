import 'package:material_ui/material_ui.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

import '../../../domain/models/recipe_model.dart';
import 'recipe_details_theme.dart';

/// Returns true only when [imageUrl] points to a custom recipe photo rather
/// than a placeholder/default recipe image.
bool hasCustomRecipeImage(String? imageUrl) {
  final trimmed = imageUrl?.trim() ?? '';
  if (trimmed.isEmpty) {
    return false;
  }
  final lower = trimmed.toLowerCase();
  if (lower.endsWith('default_recipe.jpg') ||
      lower.endsWith('default-recipe.jpg') ||
      lower.contains('/default-recipe.')) {
    return false;
  }
  return true;
}

/// A fixed-width, print-ready recipe card designed to be rendered into a PNG
/// image for sharing via the native OS share sheet.
class RecipeShareCard extends StatelessWidget {
  const RecipeShareCard({
    super.key,
    required this.recipe,
  });

  final RecipeModel recipe;

  static const double cardWidth = 400.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      width: cardWidth,
      padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 20),
      decoration: BoxDecoration(
        color: const Color(0xFFF6FAFF),
        borderRadius: BorderRadius.circular(24.0),
        border: Border.all(color: const Color(0xFFD5E3F2), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ShareCardHero(
            title: recipe.title,
            imageUrl: recipe.imageUrl,
            recipeBy: recipe.recipeBy,
            healthScore: recipe.healthScore,
          ),
          if (recipe.ingredients.isNotEmpty) ...[
            const SizedBox(height: 20),
            _ShareCardSectionHeader(
              icon: Icons.shopping_basket_outlined,
              title: l10n.ingredientsTabLabel,
              count: recipe.ingredients.length,
            ),
            const SizedBox(height: 10),
            _ShareCardIngredients(
              ingredients: recipe.ingredients,
              iconsByName: recipe.ingredientIcons,
              amountsByName: recipe.ingredientAmounts,
            ),
          ],
          if (recipe.instructions.isNotEmpty) ...[
            const SizedBox(height: 20),
            _ShareCardSectionHeader(
              icon: Icons.format_list_numbered_rounded,
              title: l10n.instructionsTabLabel,
              count: recipe.instructions.length,
            ),
            const SizedBox(height: 10),
            _ShareCardInstructions(instructions: recipe.instructions),
          ],
        ],
      ),
    );
  }
}

class _ShareCardHero extends StatelessWidget {
  const _ShareCardHero({
    required this.title,
    required this.imageUrl,
    required this.recipeBy,
    required this.healthScore,
  });

  final String title;
  final String? imageUrl;
  final String? recipeBy;
  final int healthScore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final trimmedUrl = imageUrl?.trim() ?? '';
    final hasImage = hasCustomRecipeImage(trimmedUrl);
    final isNetworkImage = trimmedUrl.startsWith('http://') ||
        trimmedUrl.startsWith('https://');

    final hasAuthor = recipeBy != null && recipeBy!.trim().isNotEmpty;
    final trimmedAuthor = recipeBy?.trim() ?? '';
    final normalizedAuthor = trimmedAuthor.toLowerCase();
    final authorText = hasAuthor
        ? (normalizedAuthor == 'ai chef'
            ? l10n.aiChefName
            : normalizedAuthor == 'chef pierre'
                ? l10n.aiChefPopupSubtitle
                : trimmedAuthor)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasImage) ...[
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.0),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1F0F3559),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16.0),
              child: SizedBox(
                width: double.infinity,
                height: 176,
                child: isNetworkImage
                    ? Image.network(
                        trimmedUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      )
                    : Image.asset(
                        trimmedUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF0F3559),
            fontSize: 22,
            height: 1.2,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        if (authorText != null || healthScore > 0) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (authorText != null)
                Text(
                  '${l10n.recipeAuthorLabel} $authorText',
                  style: const TextStyle(
                    color: Color(0xFF5A7188),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (healthScore > 0)
                Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(9, 4, 9, 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7F5EE),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFFC2E6D3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.favorite_rounded,
                        size: 13,
                        color: Color(0xFF237A57),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${l10n.shareCardHealthScoreLabel}: $healthScore',
                        style: const TextStyle(
                          color: Color(0xFF1B5E42),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ShareCardSectionHeader extends StatelessWidget {
  const _ShareCardSectionHeader({
    required this.icon,
    required this.title,
    required this.count,
  });

  final IconData icon;
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: const Color(0xFFDDEBFF),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 16,
            color: kRecipeDetailsPrimaryBlue,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF17324B),
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(7, 2, 7, 2),
          decoration: BoxDecoration(
            color: const Color(0xFFE7F0FA),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              color: Color(0xFF2E4E69),
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ShareCardIngredients extends StatelessWidget {
  const _ShareCardIngredients({
    required this.ingredients,
    required this.iconsByName,
    required this.amountsByName,
  });

  final List<String> ingredients;
  final Map<String, String> iconsByName;
  final Map<String, String> amountsByName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFE1EBF5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F3559),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < ingredients.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 12,
                thickness: 1,
                color: Color(0xFFF0F4F9),
              ),
            _ShareIngredientRow(
              name: ingredients[i],
              icon: iconsByName[ingredients[i].trim()],
              amount: amountsByName[ingredients[i].trim()],
            ),
          ],
        ],
      ),
    );
  }
}

class _ShareIngredientRow extends StatelessWidget {
  const _ShareIngredientRow({
    required this.name,
    this.icon,
    this.amount,
  });

  final String name;
  final String? icon;
  final String? amount;

  @override
  Widget build(BuildContext context) {
    final trimmedIcon = icon?.trim() ?? '';
    final trimmedAmount = amount?.trim() ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (trimmedIcon.isNotEmpty) ...[
            Text(
              trimmedIcon,
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(width: 8),
          ] else ...[
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsetsDirectional.only(end: 10, start: 4),
              decoration: const BoxDecoration(
                color: Color(0xFF8BB3D6),
                shape: BoxShape.circle,
              ),
            ),
          ],
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                color: Color(0xFF17324B),
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
          if (trimmedAmount.isNotEmpty) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 3, 8, 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F7FC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFDCE7F3)),
              ),
              child: Text(
                trimmedAmount,
                style: const TextStyle(
                  color: Color(0xFF2E4E69),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShareCardInstructions extends StatelessWidget {
  const _ShareCardInstructions({required this.instructions});

  final List<String> instructions;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFE1EBF5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F3559),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < instructions.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E4E69),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    instructions[i],
                    style: const TextStyle(
                      color: Color(0xFF17324B),
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
