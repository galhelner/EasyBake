import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'shopping_list_add_button.dart';

class ShoppingListHeaderCard extends StatelessWidget {
  const ShoppingListHeaderCard({
    super.key,
    required this.showEditButton,
    required this.isEditMode,
    required this.onToggleEditMode,
    required this.onAddItem,
  });

  final bool showEditButton;
  final bool isEditMode;
  final VoidCallback onToggleEditMode;
  final VoidCallback onAddItem;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 4, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (showEditButton) ...[
            _EditModeButton(
              isEditMode: isEditMode,
              onTap: onToggleEditMode,
            ),
            const SizedBox(width: 10),
          ],
          ShoppingListAddButton(onPressed: onAddItem),
        ],
      ),
    );
  }
}

class _EditModeButton extends StatelessWidget {
  const _EditModeButton({
    required this.isEditMode,
    required this.onTap,
  });

  final bool isEditMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 14,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: isEditMode ? const Color(0xFFEAF4EC) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isEditMode
                  ? const Color(0xFFC5DFCA)
                  : const Color(0xFFD5E3F2),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF17324B).withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isEditMode ? Icons.check_rounded : Icons.edit_rounded,
                size: 17,
                color: isEditMode
                    ? const Color(0xFF4A6852)
                    : const Color(0xFF2F5D7E),
              ),
              const SizedBox(width: 6),
              Text(
                isEditMode ? l10n.doneLabel : l10n.editActionLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isEditMode
                      ? const Color(0xFF4A6852)
                      : const Color(0xFF2F5D7E),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
