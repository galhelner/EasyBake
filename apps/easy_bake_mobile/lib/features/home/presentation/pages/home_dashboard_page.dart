import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../../profile/presentation/providers/user_preferences_notifier.dart';
import '../../../recipes/domain/models/recipe_model.dart';
import '../../../recipes/presentation/pages/recipe_create_page.dart';
import '../../../recipes/presentation/providers/recipe_providers.dart';
import '../../../recipes/presentation/widgets/ai_chef_chat_button.dart';
import '../../../shopping-list/domain/models/shopping_list_item_model.dart';
import '../../../shopping-list/presentation/providers/shopping_list_providers.dart';
import '../widgets/home_dashboard/dashboard_backdrop.dart';
import '../widgets/home_dashboard/dashboard_empty_dashboard_card.dart';
import '../widgets/home_dashboard/dashboard_health_statistics_section.dart';
import '../widgets/home_dashboard/dashboard_hero_card.dart';
import '../widgets/home_dashboard/dashboard_my_recipes_section.dart';
import '../widgets/home_dashboard/dashboard_quick_actions_row.dart';
import '../widgets/home_dashboard/dashboard_section_card.dart';
import '../widgets/home_dashboard/dashboard_shopping_list_section.dart';
import '../widgets/home_dashboard/dashboard_shopping_loading_state.dart';

class HomeDashboardPage extends ConsumerWidget {
  const HomeDashboardPage({
    super.key,
    required this.onSeeAllRecipes,
    required this.onSeeAllShoppingList,
    required this.onOpenAiChefChat,
  });

  final VoidCallback onSeeAllRecipes;
  final VoidCallback onSeeAllShoppingList;
  final VoidCallback onOpenAiChefChat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isHealthyModeEnabled = ref.watch(healthyModeEnabledProvider);
    final recipesAsync = ref.watch(recipesListProvider);
    final recipes = recipesAsync.asData?.value ?? const <RecipeModel>[];
    final isRecipesLoading = recipesAsync.isLoading && recipes.isEmpty;

    final shoppingListAsync = ref.watch(shoppingListItemsProvider);
    final optimisticChecked = ref.watch(shoppingListOptimisticCheckedProvider);
    final shoppingItems =
        shoppingListAsync.asData?.value ?? const <ShoppingListItemModel>[];

    final checkedShoppingCount = shoppingItems.where((item) {
      return optimisticChecked[item.id] ?? item.checked;
    }).length;
    final remainingShoppingCount = shoppingItems.length - checkedShoppingCount;

    final averageHealthScore = recipes.isEmpty
        ? null
        : (recipes.fold<int>(0, (sum, r) => sum + r.healthScore) /
                recipes.length)
            .round();

    final authState = ref.watch(authNotifierProvider);
    final fullName = authState.fullName?.trim();
    final displayName = fullName != null && fullName.isNotEmpty
        ? fullName
        : l10n.easyBakeUserFallback;

    Future<void> onRefresh() async {
      ref.invalidate(recipesListProvider);
      ref.invalidate(shoppingListItemsProvider);
    }

    void openCreateRecipe() {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const RecipeCreatePage()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6FAFF),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsetsDirectional.only(bottom: 2),
        child: AiChefChatButton(onTap: onOpenAiChefChat),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            const DashboardBackdrop(),
            RefreshIndicator(
              onRefresh: onRefresh,
              color: const Color(0xFF2F5D7E),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DashboardHeroCard(
                      displayName: displayName,
                      recipeCount: recipes.length,
                      averageHealthScore: averageHealthScore,
                      remainingShoppingCount: remainingShoppingCount,
                      showHealthStat: isHealthyModeEnabled,
                      onRecipesTap: onSeeAllRecipes,
                      onShoppingTap: onSeeAllShoppingList,
                    ),
                    const SizedBox(height: 16),
                    DashboardQuickActionsRow(
                      onCreateRecipe: openCreateRecipe,
                      onOpenShoppingList: onSeeAllShoppingList,
                    ),
                    const SizedBox(height: 16),
                    DashboardSectionCard(
                      icon: Icons.auto_stories_rounded,
                      title: l10n.myRecipesLabel,
                      actionLabel: l10n.seeAllLabel,
                      onActionTap: onSeeAllRecipes,
                      contentTopSpacing: 16,
                      child: DashboardMyRecipesSection(
                        l10n: l10n,
                        recipes: recipes.take(4).toList(),
                        isLoading: isRecipesLoading,
                        onSeeAllRecipes: onSeeAllRecipes,
                      ),
                    ),
                    if (isHealthyModeEnabled) ...[
                      const SizedBox(height: 16),
                      DashboardSectionCard(
                        icon: Icons.monitor_heart_rounded,
                        title: l10n.healthStatisticsLabel,
                        contentTopSpacing: 16,
                        child: DashboardHealthStatisticsSection(
                          l10n: l10n,
                          recipes: recipes,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    DashboardSectionCard(
                      icon: Icons.shopping_basket_rounded,
                      title: l10n.shoppingListPageTitle,
                      actionLabel: l10n.seeAllLabel,
                      onActionTap: onSeeAllShoppingList,
                      contentTopSpacing: 12,
                      child: shoppingListAsync.when(
                        loading: () => const DashboardShoppingLoadingState(),
                        error: (err, stack) => Text(
                          l10n.shoppingListLoadFailedMessage,
                          style: const TextStyle(
                            color: Color(0xFFFF6B6B),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        data: (items) {
                          if (items.isEmpty) {
                            return DashboardEmptyCard(
                              icon: Icons.shopping_cart_outlined,
                              title: l10n.shoppingListEmptyTitle,
                              subtitle: l10n.shoppingListEmptySubtitle,
                              actionLabel: l10n.seeAllLabel,
                              onActionTap: onSeeAllShoppingList,
                            );
                          }

                          return DashboardShoppingListSection(
                            items: items.take(5).toList(),
                            totalCount: items.length,
                            checkedCount: checkedShoppingCount,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
