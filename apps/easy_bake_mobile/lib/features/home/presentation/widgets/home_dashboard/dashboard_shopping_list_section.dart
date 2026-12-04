import 'package:easy_bake_mobile/features/shopping-list/data/services/shopping_list_service.dart';
import 'package:easy_bake_mobile/features/shopping-list/domain/models/shopping_list_item_model.dart';
import 'package:easy_bake_mobile/features/shopping-list/presentation/providers/shopping_list_providers.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class DashboardShoppingListSection extends ConsumerWidget {
  const DashboardShoppingListSection({
    super.key,
    required this.items,
    required this.totalCount,
    required this.checkedCount,
  });

  final List<ShoppingListItemModel> items;
  final int totalCount;
  final int checkedCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final optimisticChecked = ref.watch(shoppingListOptimisticCheckedProvider);
    final progress = totalCount > 0
        ? (checkedCount / totalCount).clamp(0.0, 1.0)
        : 0.0;

    Future<void> toggleChecked(ShoppingListItemModel item, bool checked) async {
      ref.read(shoppingListOptimisticCheckedProvider.notifier).updateState(
            (state) => {...state, item.id: checked},
          );

      try {
        await ref
            .read(shoppingListServiceProvider)
            .updateShoppingListItem(id: item.id, checked: checked);
      } catch (_) {
        ref.read(shoppingListOptimisticCheckedProvider.notifier).updateState(
          (state) {
            final newState = Map<String, bool>.from(state);
            newState.remove(item.id);
            return newState;
          },
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.shoppingListItemUpdateFailedMessage)),
          );
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ShoppingProgressHeader(
          label: l10n.dashboardShoppingProgressLabel(checkedCount, totalCount),
          progress: progress,
        ),
        const SizedBox(height: 12),
        for (var index = 0; index < items.length; index++) ...[
          _ShoppingPreviewItem(
            item: items[index],
            isChecked: optimisticChecked[items[index].id] ?? items[index].checked,
            onToggle: (checked) => toggleChecked(items[index], checked),
          ),
          if (index != items.length - 1) const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _ShoppingProgressHeader extends StatelessWidget {
  const _ShoppingProgressHeader({
    required this.label,
    required this.progress,
  });

  final String label;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF2E4E69).withValues(alpha: 0.8),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 6,
            color: const Color(0xFFE5EEF7),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: progress,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF5F8E68),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ShoppingPreviewItem extends StatelessWidget {
  const _ShoppingPreviewItem({
    required this.item,
    required this.isChecked,
    required this.onToggle,
  });

  final ShoppingListItemModel item;
  final bool isChecked;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final textColor = isChecked
        ? const Color(0xFF5D6F69)
        : const Color(0xFF17324B);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onToggle(!isChecked),
        borderRadius: BorderRadius.circular(14.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: isChecked
                ? const Color(0xFFEAF4EC)
                : const Color(0xFFF6FAFF),
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(
              color: isChecked
                  ? const Color(0xFF5F8E68).withValues(alpha: 0.3)
                  : const Color(0xFFDCE7F1),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: isChecked,
                  activeColor: const Color(0xFF5F8E68),
                  checkColor: Colors.white,
                  side: BorderSide(
                    color: isChecked
                        ? const Color(0xFF5F8E68)
                        : const Color(0xFF2E4E69),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  onChanged: (value) => onToggle(value ?? false),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: const VisualDensity(
                    horizontal: -4,
                    vertical: -4,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              if (item.ingredient.icon.trim().isNotEmpty) ...[
                Text(
                  item.ingredient.icon.trim(),
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  item.ingredient.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    decoration: isChecked
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    decorationColor: const Color(0xFF5D6F69),
                    decorationThickness: 2,
                  ),
                ),
              ),
              if (item.amount != null && item.amount!.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isChecked
                        ? const Color(0xFFD0E6D4)
                        : const Color(0xFFDDEBFF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    item.amount!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isChecked
                          ? const Color(0xFF4A6852)
                          : const Color(0xFF2F5D7E),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
