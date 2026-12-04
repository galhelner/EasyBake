import 'dart:async';

import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../recipes/data/services/recipe_service.dart';
import '../../../recipes/presentation/widgets/recipe_list/delete_confirmation_dialog.dart';
import '../../../recipes/presentation/widgets/recipe_list/deleting_status_card.dart';
import '../../data/services/shopping_list_service.dart';
import '../../domain/models/shopping_list_item_model.dart';
import '../providers/shopping_list_providers.dart';
import '../widgets/ingredient_editor_dialog.dart';
import '../widgets/shopping_list_empty_state.dart';
import '../widgets/shopping_list_error_state.dart';
import '../widgets/shopping_list_header_card.dart';
import '../widgets/shopping_list_item_card.dart';
import '../widgets/shopping_list_loading_state.dart';
import '../widgets/shopping_list_progress_bar.dart';

class ShoppingListPage extends ConsumerStatefulWidget {
  const ShoppingListPage({super.key});

  @override
  ConsumerState<ShoppingListPage> createState() => _ShoppingListPageState();
}

class _ShoppingListPageState extends ConsumerState<ShoppingListPage> {
  bool _isEditMode = false;

  Future<void> _refreshList() async {
    ref.invalidate(shoppingListItemsProvider);
  }

  void _showSnackBar(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addItem() async {
    final l10n = AppLocalizations.of(context)!;
    await _showEditorDialog(
      title: l10n.shoppingListAddItemTitle,
      initialName: '',
      initialAmount: '',
      confirmLabel: l10n.addButtonLabel,
      onConfirm: (ingredientName, amount) async {
        if (ingredientName.isEmpty) return;
        try {
          await ref
              .read(shoppingListServiceProvider)
              .addShoppingListItem(
                ingredientName: ingredientName,
                amount: amount.isNotEmpty ? amount : null,
              );
          ref.invalidate(shoppingListItemsProvider);
        } catch (_) {
          rethrow;
        }
      },
    );
  }

  Future<void> _editItem(ShoppingListItemModel item) async {
    final l10n = AppLocalizations.of(context)!;
    await _showEditorDialog(
      title: l10n.shoppingListEditItemTitle,
      initialName: item.ingredient.name,
      initialAmount: item.amount ?? '',
      confirmLabel: l10n.saveButtonLabel,
      onConfirm: (ingredientName, amount) async {
        if (ingredientName.isEmpty) return;
        try {
          await ref
              .read(shoppingListServiceProvider)
              .updateShoppingListItem(
                id: item.id,
                ingredientName: ingredientName,
                amount: amount.isNotEmpty ? amount : null,
              );
          ref.invalidate(shoppingListItemsProvider);
          _showSnackBar(l10n.shoppingListItemUpdatedMessage);
        } catch (_) {
          _showSnackBar(l10n.shoppingListItemUpdateFailedMessage);
          rethrow;
        }
      },
    );
  }

  Future<void> _toggleChecked(ShoppingListItemModel item, bool checked) async {
    final l10n = AppLocalizations.of(context)!;
    ref
        .read(shoppingListOptimisticCheckedProvider.notifier)
        .updateState((state) => {...state, item.id: checked});

    try {
      await ref
          .read(shoppingListServiceProvider)
          .updateShoppingListItem(id: item.id, checked: checked);
    } catch (_) {
      ref.read(shoppingListOptimisticCheckedProvider.notifier).updateState((
        state,
      ) {
        final newState = Map<String, bool>.from(state);
        newState.remove(item.id);
        return newState;
      });
      _showSnackBar(l10n.shoppingListItemUpdateFailedMessage);
    }
  }

  Future<void> _deleteItem(ShoppingListItemModel item) async {
    final l10n = AppLocalizations.of(context)!;
    await showDeleteConfirmationDialog(
      context,
      message: l10n.confirmDeleteShoppingListItemMessage,
      onDelete: () async {
        await _performDelete(item);
      },
    );
  }

  Future<void> _performDelete(ShoppingListItemModel item) async {
    if (!mounted) return;

    var isDeleting = true;
    var deleteSucceeded = false;
    String? deleteErrorMessage;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext)!;

        return StatefulBuilder(
          builder: (ctx, setState) {
            if (isDeleting) {
              Future.microtask(() async {
                try {
                  await ref
                      .read(shoppingListServiceProvider)
                      .deleteShoppingListItem(item.id);
                  deleteSucceeded = true;
                  if (dialogContext.mounted) {
                    setState(() {
                      isDeleting = false;
                    });
                  }
                  ref.invalidate(shoppingListItemsProvider);
                } catch (_) {
                  deleteSucceeded = false;
                  deleteErrorMessage = l10n.shoppingListItemDeleteFailedMessage;
                  if (dialogContext.mounted) {
                    setState(() {
                      isDeleting = false;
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
                child: DeletingStatusCard(
                  isDeleting: isDeleting,
                  deleteSucceeded: deleteSucceeded,
                  deleteErrorMessage: deleteErrorMessage,
                  deletingMessage: l10n.deletingShoppingListItemMessage,
                  deletedMessage: l10n.shoppingListItemDeletedMessage,
                  onOk: () {
                    Navigator.of(dialogContext).pop();
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showEditorDialog({
    required String title,
    required String initialName,
    required String initialAmount,
    required String confirmLabel,
    required Future<void> Function(String, String) onConfirm,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return IngredientEditorDialog(
          title: title,
          initialName: initialName,
          initialAmount: initialAmount,
          confirmLabel: confirmLabel,
          recipeService: ref.read(recipeServiceProvider),
          onConfirm: onConfirm,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final shoppingListAsync = ref.watch(shoppingListItemsProvider);
    final optimisticChecked = ref.watch(shoppingListOptimisticCheckedProvider);

    ref.listen<AsyncValue<List<ShoppingListItemModel>>>(
      shoppingListItemsProvider,
      (previous, next) {
        if (next is AsyncData) {
          ref
              .read(shoppingListOptimisticCheckedProvider.notifier)
              .setState(const {});
          final items = next.value;
          if (items == null || items.isEmpty) {
            if (_isEditMode) {
              setState(() {
                _isEditMode = false;
              });
            }
          }
        }
      },
    );

    final loadedItems = shoppingListAsync.asData?.value;
    final hasItems = loadedItems != null && loadedItems.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F7FB),
      body: SafeArea(
        child: Stack(
          children: [
            const _ShoppingListBackdrop(),
            RefreshIndicator(
              onRefresh: _refreshList,
              color: const Color(0xFF17324B),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      16,
                      16,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: ShoppingListHeaderCard(
                        showEditButton: hasItems,
                        isEditMode: _isEditMode,
                        onToggleEditMode: () {
                          setState(() {
                            _isEditMode = !_isEditMode;
                          });
                        },
                        onAddItem: _addItem,
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  ...shoppingListAsync.when(
                    loading: () => const [
                      SliverPadding(
                        padding: EdgeInsetsDirectional.fromSTEB(16, 0, 16, 32),
                        sliver: SliverToBoxAdapter(
                          child: ShoppingListLoadingState(),
                        ),
                      ),
                    ],
                    error: (error, _) => [
                      SliverPadding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          0,
                          16,
                          32,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: ShoppingListErrorState(
                            message: error.toString().replaceFirst(
                              'Exception: ',
                              '',
                            ),
                            onRetry: _refreshList,
                          ),
                        ),
                      ),
                    ],
                    data: (items) {
                      if (items.isEmpty) {
                        if (shoppingListAsync.isLoading) {
                          return const [
                            SliverPadding(
                              padding: EdgeInsetsDirectional.fromSTEB(
                                16,
                                0,
                                16,
                                32,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: ShoppingListLoadingState(),
                              ),
                            ),
                          ];
                        }
                        return [
                          SliverPadding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              16,
                              0,
                              16,
                              32,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: ShoppingListEmptyState(
                                onAddItem: _addItem,
                              ),
                            ),
                          ),
                        ];
                      }

                      final checkedCount = items.where((item) {
                        return optimisticChecked[item.id] ?? item.checked;
                      }).length;

                      return [
                        SliverPadding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 16,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: ShoppingListProgressBar(
                              totalCount: items.length,
                              checkedCount: checkedCount,
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 14)),
                        SliverPadding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            20,
                            0,
                            20,
                            8,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Text(
                              l10n.recipeItemsCount(items.length),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF5D7489),
                              ),
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            16,
                            0,
                            16,
                            32,
                          ),
                          sliver: _isEditMode
                              ? SliverList.separated(
                                  itemCount: items.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final item = items[index];
                                    return ShoppingListItemCard(
                                      key: ValueKey(item.id),
                                      item: item.copyWith(
                                        checked:
                                            optimisticChecked[item.id] ??
                                            item.checked,
                                      ),
                                      onToggleChecked: (value) =>
                                          _toggleChecked(item, value),
                                      onEdit: () => _editItem(item),
                                      onDelete: () => _deleteItem(item),
                                      isEditMode: _isEditMode,
                                    );
                                  },
                                )
                              : SliverReorderableList(
                                  itemCount: items.length,
                                  proxyDecorator: (child, index, animation) {
                                    return Material(
                                      color: Colors.transparent,
                                      elevation: 6,
                                      shadowColor: const Color(
                                        0xFF17324B,
                                      ).withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(16),
                                      child: child,
                                    );
                                  },
                                  onReorder: (oldIndex, newIndex) {
                                    final targetIndex = newIndex > oldIndex
                                        ? newIndex - 1
                                        : newIndex;
                                    ref
                                        .read(
                                          shoppingListItemsProvider.notifier,
                                        )
                                        .reorderItems(oldIndex, targetIndex);
                                  },
                                  itemBuilder: (context, index) {
                                    final item = items[index];
                                    return Padding(
                                      key: ValueKey(item.id),
                                      padding: EdgeInsets.only(
                                        bottom: index == items.length - 1
                                            ? 0
                                            : 8,
                                      ),
                                      child: ReorderableDelayedDragStartListener(
                                        index: index,
                                        child: ShoppingListItemCard(
                                          item: item.copyWith(
                                            checked:
                                                optimisticChecked[item.id] ??
                                                item.checked,
                                          ),
                                          onToggleChecked: (value) =>
                                              _toggleChecked(item, value),
                                          onEdit: () => _editItem(item),
                                          onDelete: () => _deleteItem(item),
                                          isEditMode: _isEditMode,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ];
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShoppingListBackdrop extends StatelessWidget {
  const _ShoppingListBackdrop();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.expand(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF3F7FB), Color(0xFFEAF2FB), Color(0xFFFDF8EF)],
            stops: [0.0, 0.52, 1.0],
          ),
        ),
      ),
    );
  }
}
