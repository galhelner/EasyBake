import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/widgets/skeleton.dart';
import '../../../../recipes/domain/models/recipe_model.dart';
import 'dashboard_section_card.dart';

class DashboardRecipeOfTheDayCard extends StatelessWidget {
  const DashboardRecipeOfTheDayCard({
    super.key,
    required this.recipeAsync,
    required this.showHealthBadge,
    required this.isSaving,
    this.isSaved = false,
    required this.onViewRecipe,
    required this.onSaveRecipe,
    required this.onRetry,
  });

  final AsyncValue<RecipeModel> recipeAsync;
  final bool showHealthBadge;
  final bool isSaving;
  final bool isSaved;
  final ValueChanged<RecipeModel> onViewRecipe;
  final ValueChanged<RecipeModel> onSaveRecipe;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return DashboardSectionCard(
      icon: Icons.auto_awesome_rounded,
      title: l10n.recipeOfTheDayTitle,
      badgeText: l10n.recipeOfTheDayChefBadge,
      contentTopSpacing: 14,
      child: recipeAsync.when(
        loading: () => const _RecipeOfTheDayLoadingState(),
        error: (_, _) => _RecipeOfTheDayErrorState(
          message: l10n.recipeOfTheDayUnavailable,
          retryLabel: l10n.aiChefPopupRefreshLabel,
          onRetry: onRetry,
        ),
        data: (recipe) => _RecipeOfTheDayContent(
          recipe: recipe,
          showHealthBadge: showHealthBadge,
          isSaving: isSaving,
          isSaved: isSaved,
          onViewRecipe: () => onViewRecipe(recipe),
          onSaveRecipe: () => onSaveRecipe(recipe),
        ),
      ),
    );
  }
}

class _RecipeOfTheDayLoadingState extends StatelessWidget {
  const _RecipeOfTheDayLoadingState();

  @override
  Widget build(BuildContext context) {
    return const SkeletonScope(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Skeleton(height: 144, borderRadius: 14),
          SizedBox(height: 12),
          Skeleton(height: 20, width: 200, borderRadius: 6),
          SizedBox(height: 8),
          Skeleton(height: 14, width: 120, borderRadius: 6),
          SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: Skeleton(height: 42, borderRadius: 12)),
              SizedBox(width: 10),
              Expanded(child: Skeleton(height: 42, borderRadius: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecipeOfTheDayErrorState extends StatelessWidget {
  const _RecipeOfTheDayErrorState({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF6FAFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCE7F1)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: Color(0xFF2F5D7E),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF17324B),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onRetry,
            child: Text(
              retryLabel,
              style: const TextStyle(
                color: Color(0xFF2F5D7E),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecipeOfTheDayContent extends StatelessWidget {
  const _RecipeOfTheDayContent({
    required this.recipe,
    required this.showHealthBadge,
    required this.isSaving,
    required this.isSaved,
    required this.onViewRecipe,
    required this.onSaveRecipe,
  });

  final RecipeModel recipe;
  final bool showHealthBadge;
  final bool isSaving;
  final bool isSaved;
  final VoidCallback onViewRecipe;
  final VoidCallback onSaveRecipe;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final imageUrl = recipe.imageUrl?.trim();
    final hasRemoteImage =
        imageUrl != null &&
        imageUrl.isNotEmpty &&
        (imageUrl.startsWith('http://') || imageUrl.startsWith('https://'));
    final healthColor = _healthColor(recipe.healthScore);
    final healthLabel = _healthLabel(l10n, recipe.healthScore);
    final healthIcon = _healthIcon(recipe.healthScore);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF6FAFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDCE7F1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              SizedBox(
                height: 144,
                width: double.infinity,
                child: hasRemoteImage
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Image.asset(
                          'assets/default_recipe.jpg',
                          fit: BoxFit.cover,
                        ),
                      )
                    : Image.asset(
                        'assets/default_recipe.jpg',
                        fit: BoxFit.cover,
                      ),
              ),
              if (showHealthBadge)
                Positioned.directional(
                  textDirection: Directionality.of(context),
                  top: 10,
                  end: 10,
                  child: Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: healthColor.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: healthColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          healthIcon,
                          color: Colors.white,
                          size: 13,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          healthLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF0F3559),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.ingredientCountLabel(recipe.ingredients.length),
                  style: const TextStyle(
                    color: Color(0xFF2E4E69),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onViewRecipe,
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                        label: Text(l10n.recipeOfTheDayViewButton),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF2F5D7E),
                          side: const BorderSide(color: Color(0xFF8BB3D6)),
                          minimumSize: const Size(0, 42),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        height: 42,
                        decoration: BoxDecoration(
                          gradient: isSaved
                              ? const LinearGradient(
                                  colors: [Color(0xFFEAF7EE), Color(0xFFDDF3E4)],
                                  begin: AlignmentDirectional.topStart,
                                  end: AlignmentDirectional.bottomEnd,
                                )
                              : const LinearGradient(
                                  colors: [Color(0xFFEAF3FD), Color(0xFFDDEBFF)],
                                  begin: AlignmentDirectional.topStart,
                                  end: AlignmentDirectional.bottomEnd,
                                ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSaved
                                ? const Color(0xFF81C784).withValues(alpha: 0.7)
                                : const Color(0xFF8BB3D6).withValues(alpha: 0.55),
                          ),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            onTap: (isSaving || isSaved) ? null : onSaveRecipe,
                            borderRadius: BorderRadius.circular(12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (isSaving)
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color(0xFF2F5D7E),
                                    ),
                                  )
                                else
                                  Icon(
                                    isSaved
                                        ? Icons.bookmark_added_rounded
                                        : Icons.bookmark_add_outlined,
                                    size: 18,
                                    color: isSaved
                                        ? const Color(0xFF2E7D32)
                                        : const Color(0xFF2F5D7E),
                                  ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    isSaved
                                        ? l10n.recipeOfTheDaySavedButton
                                        : l10n.recipeOfTheDaySaveButton,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isSaved
                                          ? const Color(0xFF2E7D32)
                                          : const Color(0xFF0F3559),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _healthColor(int score) {
    if (score >= 70) {
      return const Color(0xFF2E7D32);
    }
    if (score >= 40) {
      return const Color(0xFFF9A825);
    }
    return const Color(0xFFC62828);
  }

  String _healthLabel(AppLocalizations l10n, int score) {
    if (score >= 70) {
      return l10n.healthyBadgeLabel;
    }
    if (score >= 40) {
      return l10n.averageBadgeLabel;
    }
    return l10n.unhealthyBadgeLabel;
  }

  IconData _healthIcon(int score) {
    if (score >= 70) {
      return Icons.favorite;
    }
    return Icons.warning_rounded;
  }
}
