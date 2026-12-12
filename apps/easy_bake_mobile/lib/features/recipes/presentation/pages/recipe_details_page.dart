import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

import '../../../ai-chat/data/services/chat_service.dart';
import '../../../ai-chat/presentation/pages/ai_chef_chat_popup_page.dart';
import '../../data/services/recipe_service.dart';
import '../../domain/models/recipe_model.dart';
import '../providers/recipe_providers.dart';
import '../widgets/recipe_details/recipe_details_ai_assistant_button.dart';
import '../widgets/recipe_details/recipe_details_hero.dart';
import '../widgets/recipe_details/recipe_details_ingredient_list.dart';
import '../widgets/recipe_details/recipe_details_instruction_list.dart';
import '../widgets/recipe_details/recipe_details_skeleton.dart';
import '../widgets/recipe_details/recipe_details_tab_bar.dart';
import '../widgets/recipe_details/recipe_details_theme.dart';
import '../widgets/recipe_details/recipe_details_top_bar.dart';
import '../widgets/recipe_details/recipe_share_exporter.dart';
import '../widgets/recipe_details/saving_status_card.dart';
import '../widgets/recipe_list/delete_confirmation_dialog.dart';
import 'recipe_create_page.dart';

enum _RecipeDetailTab { ingredients, instructions }

enum _RecipeAction { share, edit, delete }

class RecipeDetailsPage extends ConsumerStatefulWidget {
  final RecipeModel initialRecipe;
  final bool showSaveButton;

  /// When true, after a successful save the user is returned to the previous
  /// route (e.g. community chat) when they tap OK on the confirmation dialog.
  final bool popRouteAfterSaveAcknowledged;

  const RecipeDetailsPage({
    super.key,
    required this.initialRecipe,
    this.showSaveButton = false,
    this.popRouteAfterSaveAcknowledged = false,
  });

  @override
  ConsumerState<RecipeDetailsPage> createState() => _RecipeDetailsPageState();
}

class _RecipeDetailsPageState extends ConsumerState<RecipeDetailsPage> {
  static const _kLogoAssetPath = 'assets/app_logo.png';
  static const double _kExpandedHeaderHeight = 196;
  static const double _kCollapsedToolbarHeight = 56;

  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _collapseProgress = ValueNotifier<double>(0);

  late RecipeModel _recipe;
  _RecipeDetailTab _selectedTab = _RecipeDetailTab.ingredients;
  double _ingredientScale = 1;
  bool _isRefreshing = false;
  bool _isDeleting = false;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _recipe = widget.initialRecipe;
    _scrollController.addListener(_onScroll);
    _refreshRecipeData();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _collapseProgress.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    const maxScroll = _kExpandedHeaderHeight - _kCollapsedToolbarHeight;
    final next = (_scrollController.offset / maxScroll).clamp(0.0, 1.0);
    if ((next - _collapseProgress.value).abs() > 0.01) {
      _collapseProgress.value = next;
    }
  }

  Future<void> _refreshRecipeData() async {
    final id = _recipe.id;
    if (id == null || id.isEmpty) {
      return;
    }

    setState(() {
      _isRefreshing = true;
    });

    try {
      final service = ref.read(recipeServiceProvider);
      final updated = await service.fetchRecipeById(id);
      if (!mounted) {
        return;
      }
      setState(() {
        _recipe = updated;
      });
    } catch (_) {
      // Keep initial card data visible if refresh fails.
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  Future<void> _shareRecipe() async {
    if (_isSharing) {
      return;
    }
    setState(() {
      _isSharing = true;
    });
    try {
      await shareRecipeAsImage(context, recipe: _recipe);
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  Future<void> _handleRecipeAction(_RecipeAction action) async {
    switch (action) {
      case _RecipeAction.share:
        await _shareRecipe();
        return;
      case _RecipeAction.edit:
        await _openEditRecipePage();
        return;
      case _RecipeAction.delete:
        await _confirmAndDelete();
    }
  }

  Future<void> _handleMenuAction(String action) async {
    if (action == 'share') {
      await _handleRecipeAction(_RecipeAction.share);
      return;
    }
    if (action == 'edit') {
      await _handleRecipeAction(_RecipeAction.edit);
      return;
    }
    if (action == 'delete') {
      await _handleRecipeAction(_RecipeAction.delete);
    }
  }

  Future<void> _openEditRecipePage({bool focusInstructions = false}) async {
    final updatedRecipe = await Navigator.of(context).push<RecipeModel>(
      MaterialPageRoute(
        builder: (_) => RecipeCreatePage(
          initialRecipe: _recipe,
          focusInstructions: focusInstructions,
        ),
      ),
    );

    if (!mounted || updatedRecipe == null) {
      return;
    }

    setState(() {
      _recipe = updatedRecipe;
    });

    ref.invalidate(recipesListProvider);
  }

  Future<void> _confirmAndDelete() async {
    final l10n = AppLocalizations.of(context)!;
    final id = _recipe.id;
    if (id == null || id.isEmpty) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.recipeCannotBeDeletedYetMessage)),
      );
      return;
    }

    await showDeleteConfirmationDialog(
      context,
      onDelete: () async {
        if (!mounted) {
          return;
        }

        setState(() {
          _isDeleting = true;
        });

        try {
          await ref.read(recipeServiceProvider).deleteRecipe(id);
          ref.invalidate(recipesListProvider);
          if (mounted) {
            Navigator.of(context).pop();
          }
        } on DioException catch (error) {
          if (!mounted) {
            return;
          }
          final status = error.response?.statusCode;
          final message = status == 404
              ? l10n.recipeNotFoundMessage
              : l10n.couldNotDeleteRecipeMessage;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(message)));
        } catch (_) {
          if (!mounted) {
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.couldNotDeleteRecipeMessage)),
          );
        } finally {
          if (mounted) {
            setState(() {
              _isDeleting = false;
            });
          }
        }
      },
    );
  }

  String _userFacingSaveError(Object error) {
    final l10n = AppLocalizations.of(context)!;
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        final err = data['error'];
        if (err is String && err.trim().isNotEmpty) {
          return err.trim();
        }
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return l10n.requestTimedOutMessage;
      }
    }
    return l10n.couldNotSaveRecipeMessage;
  }

  Future<void> showSavingDialogAndSave() async {
    var isSaving = true;
    var saveSucceeded = false;
    String? saveErrorMessage;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            if (isSaving) {
              Future.microtask(() async {
                try {
                  await ref
                      .read(recipeServiceProvider)
                      .createRecipeCopyWithRemoteImage(_recipe);
                  saveSucceeded = true;
                  if (dialogContext.mounted) {
                    setState(() {
                      isSaving = false;
                    });
                  }
                  ref.invalidate(recipesListProvider);
                } catch (e) {
                  saveSucceeded = false;
                  saveErrorMessage = _userFacingSaveError(e);
                  if (dialogContext.mounted) {
                    setState(() {
                      isSaving = false;
                    });
                  }
                }
              });
            }

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 24,
              ),
              child: Center(
                child: SavingStatusCard(
                  isSaving: isSaving,
                  saveSucceeded: saveSucceeded,
                  saveErrorMessage: saveErrorMessage,
                  onOk: () {
                    Navigator.of(dialogContext).pop();
                    if (saveSucceeded &&
                        widget.popRouteAfterSaveAcknowledged &&
                        mounted) {
                      Navigator.of(context).maybePop();
                    }
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeCode = Localizations.localeOf(context).languageCode;

    final ingredients = _recipe.ingredients
        .map((name) => _recipe.localizedIngredientName(name, localeCode))
        .toList();
    final instructions = _recipe.localizedInstructions(localeCode);

    return Scaffold(
      backgroundColor: kRecipeDetailsPageBackground,
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: RecipeDetailsAiAssistantButton(
        onTap: () {
          showAiChefChatPopup(
            context,
            pageContext: 'recipe_detail',
            recipeId: _recipe.id,
            chatService: ref.read(chatServiceProvider),
            onOpenRecipeCreated: (recipePayload) {
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                final savedRecipe = await Navigator.of(context)
                    .push<RecipeModel>(
                      MaterialPageRoute(
                        builder: (_) =>
                            RecipeCreatePage(initialRecipeJson: recipePayload),
                      ),
                    );

                if (savedRecipe != null && context.mounted) {
                  notifyRecipeSaved(savedRecipe.localizedTitle(localeCode));
                }
              });
            },
          );
        },
      ),
      body: SafeArea(
        child: Stack(
          children: [
            if (_isRefreshing)
              const RecipeDetailsSkeleton()
            else
              CustomScrollView(
                controller: _scrollController,
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    elevation: 0,
                    scrolledUnderElevation: 0,
                    backgroundColor: kRecipeDetailsPageBackground,
                    surfaceTintColor: Colors.transparent,
                    automaticallyImplyLeading: false,
                    toolbarHeight: _kCollapsedToolbarHeight,
                    expandedHeight: _kExpandedHeaderHeight,
                    titleSpacing: 0,
                    title: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: ValueListenableBuilder<double>(
                        valueListenable: _collapseProgress,
                        builder: (context, progress, _) {
                          final titleOpacity = ((progress - 0.65) / 0.35).clamp(
                            0.0,
                            1.0,
                          );
                          return RecipeDetailsTopBar(
                            onBack: () => Navigator.of(context).maybePop(),
                            onMenuSelected: _handleMenuAction,
                            isMenuDisabled: _isDeleting || _isSharing,
                            showSaveButton: widget.showSaveButton,
                            onSave: showSavingDialogAndSave,
                            onShare: _isSharing ? null : _shareRecipe,
                            collapsedTitle: _recipe.localizedTitle(localeCode),
                            collapsedTitleOpacity: titleOpacity,
                          );
                        },
                      ),
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      collapseMode: CollapseMode.parallax,
                      background: Padding(
                        padding: const EdgeInsets.only(top: 52),
                        child: RecipeDetailsHero(
                          title: _recipe.localizedTitle(localeCode),
                          imageUrl: _recipe.imageUrl,
                          recipeBy: _recipe.recipeBy,
                        ),
                      ),
                    ),
                  ),
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _StickyTabBarDelegate(
                      child: Container(
                        color: kRecipeDetailsPageBackground,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        alignment: Alignment.center,
                        child: RecipeDetailsTabBar(
                          isIngredientsSelected:
                              _selectedTab == _RecipeDetailTab.ingredients,
                          onIngredientsTap: () {
                            setState(() {
                              _selectedTab = _RecipeDetailTab.ingredients;
                            });
                          },
                          onInstructionsTap: () {
                            setState(() {
                              _selectedTab = _RecipeDetailTab.instructions;
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 160),
                    sliver: SliverToBoxAdapter(
                      child: _selectedTab == _RecipeDetailTab.ingredients
                          ? RecipeDetailsIngredientList(
                              items: ingredients,
                              amountsByName: _recipe.localizedIngredientAmounts(
                                localeCode,
                              ),
                              scale: _ingredientScale,
                              onScaleChanged: (value) {
                                setState(() {
                                  _ingredientScale = value;
                                });
                              },
                            )
                          : RecipeDetailsInstructionList(
                              items: instructions,
                              onAddInstructions: widget.showSaveButton
                                  ? null
                                  : () => _openEditRecipePage(
                                      focusInstructions: true,
                                    ),
                            ),
                    ),
                  ),
                ],
              ),
            if (_isDeleting)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.24),
                  child: Center(
                    child: Container(
                      width: 230,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 24,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            _kLogoAssetPath,
                            width: 56,
                            height: 56,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.deletingYourRecipeMessage,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF2E4E69),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: const LinearProgressIndicator(
                              minHeight: 7,
                              backgroundColor: Color(0xFFD7E6F1),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                kRecipeDetailsPrimaryBlue,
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
      ),
    );
  }
}

class _StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  const _StickyTabBarDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 64;

  @override
  double get maxExtent => 64;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _StickyTabBarDelegate oldDelegate) {
    return oldDelegate.child != child;
  }
}
