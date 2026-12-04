import 'package:easy_bake_mobile/features/shopping-list/domain/models/shopping_list_item_model.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class ShoppingListItemCard extends StatelessWidget {
  const ShoppingListItemCard({
    super.key,
    required this.item,
    required this.onToggleChecked,
    required this.onEdit,
    required this.onDelete,
    required this.isEditMode,
    this.dragHandle,
  });

  final ShoppingListItemModel item;
  final ValueChanged<bool> onToggleChecked;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool isEditMode;
  final Widget? dragHandle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final checked = item.checked;
    final textColor = checked
        ? const Color(0xFF5D6F69)
        : const Color(0xFF17324B);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      constraints: const BoxConstraints(minHeight: 58),
      decoration: BoxDecoration(
        color: checked ? const Color(0xFFF2F8F3) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: checked ? const Color(0xFFCFE4D3) : const Color(0xFFE2EBF3),
        ),
        boxShadow: checked
            ? const []
            : [
                BoxShadow(
                  color: const Color(0xFF17324B).withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => onToggleChecked(!checked),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            child: Row(
              children: [
                _AnimatedCheckBox(
                  checked: checked,
                  onTap: () => onToggleChecked(!checked),
                ),
                const SizedBox(width: 12),
                if (item.ingredient.icon.trim().isNotEmpty) ...[
                  _IngredientAvatar(ingredient: item.ingredient),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: checked ? 0.72 : 1.0,
                    child: isEditMode
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _IngredientNameText(
                                name: item.ingredient.name,
                                checked: checked,
                                textColor: textColor,
                              ),
                              if (item.amount != null &&
                                  item.amount!.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                _AmountPill(
                                  amount: item.amount!,
                                  checked: checked,
                                ),
                              ],
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: _IngredientNameText(
                                  name: item.ingredient.name,
                                  checked: checked,
                                  textColor: textColor,
                                ),
                              ),
                              if (item.amount != null &&
                                  item.amount!.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                _AmountPill(
                                  amount: item.amount!,
                                  checked: checked,
                                ),
                              ],
                            ],
                          ),
                  ),
                ),
                if (isEditMode) ...[
                  const SizedBox(width: 8),
                  _ActionIconButton(
                    icon: Icons.edit_outlined,
                    tooltip: l10n.editActionLabel,
                    iconColor: const Color(0xFF2F5D7E),
                    backgroundColor: const Color(0xFFF0F6FF),
                    borderColor: const Color(0xFFDAE6F5),
                    onTap: onEdit,
                  ),
                  const SizedBox(width: 8),
                  _ActionIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: l10n.deleteActionLabel,
                    iconColor: const Color(0xFFD14343),
                    backgroundColor: const Color(0xFFFFF4F4),
                    borderColor: const Color(0xFFF4D1D1),
                    onTap: onDelete,
                  ),
                  if (dragHandle != null) ...[
                    const SizedBox(width: 8),
                    dragHandle!,
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedCheckBox extends StatelessWidget {
  const _AnimatedCheckBox({
    required this.checked,
    required this.onTap,
  });

  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: checked ? const Color(0xFF5F8E68) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: checked ? const Color(0xFF5F8E68) : const Color(0xFF8BB3D6),
            width: 1.8,
          ),
        ),
        alignment: Alignment.center,
        child: AnimatedScale(
          scale: checked ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutBack,
          child: const Icon(
            Icons.check_rounded,
            size: 16,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _IngredientAvatar extends StatelessWidget {
  const _IngredientAvatar({required this.ingredient});

  final ShoppingListIngredientModel ingredient;

  @override
  Widget build(BuildContext context) {
    final icon = ingredient.icon.trim();
    if (icon.isEmpty) {
      return const SizedBox.shrink();
    }

    return Text(
      icon,
      style: const TextStyle(fontSize: 20, height: 1.0),
    );
  }
}

class _IngredientNameText extends StatelessWidget {
  const _IngredientNameText({
    required this.name,
    required this.checked,
    required this.textColor,
  });

  final String name;
  final bool checked;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Text(
      name,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: textColor,
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        height: 1.25,
        decoration: checked ? TextDecoration.lineThrough : TextDecoration.none,
        decorationColor: const Color(0xFF5D6F69),
        decorationThickness: 2,
      ),
    );
  }
}

class _AmountPill extends StatelessWidget {
  const _AmountPill({
    required this.amount,
    required this.checked,
  });

  final String amount;
  final bool checked;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: checked ? const Color(0xFFD8EBD9) : const Color(0xFFEAF2FA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: checked ? const Color(0xFFBBD7BF) : const Color(0xFFD6E5F3),
        ),
      ),
      child: Text(
        amount,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: checked ? const Color(0xFF4A6852) : const Color(0xFF2F5D7E),
        ),
      ),
    );
  }
}

class _ActionIconButton extends StatelessWidget {
  const _ActionIconButton({
    required this.icon,
    required this.tooltip,
    required this.iconColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color iconColor;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        splashRadius: 18,
        icon: Icon(icon, size: 16, color: iconColor),
      ),
    );
  }
}
