import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class DashboardQuickActionsRow extends StatelessWidget {
  const DashboardQuickActionsRow({
    super.key,
    required this.onCreateRecipe,
    required this.onOpenShoppingList,
  });

  final VoidCallback onCreateRecipe;
  final VoidCallback onOpenShoppingList;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Row(
      children: [
        Expanded(
          child: _QuickActionTile(
            icon: Icons.add_circle_outline_rounded,
            label: l10n.dashboardQuickActionNewRecipe,
            isPrimary: true,
            onTap: onCreateRecipe,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionTile(
            icon: Icons.checklist_rounded,
            label: l10n.dashboardQuickActionShopping,
            onTap: onOpenShoppingList,
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(16.0);

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: isPrimary
            ? const LinearGradient(
                colors: [Color(0xFFEAF3FD), Color(0xFFDDEBFF)],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              )
            : null,
        color: isPrimary ? null : Colors.white.withValues(alpha: 0.96),
        border: Border.all(
          color: isPrimary
              ? const Color(0xFF8BB3D6).withValues(alpha: 0.55)
              : const Color(0xFFDCE7F1),
        ),
        boxShadow: [
          BoxShadow(
            color: (isPrimary
                    ? const Color(0xFF8BB3D6)
                    : const Color(0xFF0F3559))
                .withValues(alpha: isPrimary ? 0.18 : 0.05),
            blurRadius: isPrimary ? 14 : 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isPrimary
                        ? Colors.white.withValues(alpha: 0.85)
                        : const Color(0xFFDDEBFF).withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: const Color(0xFF2F5D7E),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF0F3559),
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
    );
  }
}
