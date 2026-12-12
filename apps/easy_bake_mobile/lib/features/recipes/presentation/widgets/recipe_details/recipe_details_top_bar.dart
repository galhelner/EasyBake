import 'package:material_ui/material_ui.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

import 'recipe_details_theme.dart';
import 'save_confirmation_dialog.dart';

class RecipeDetailsTopBar extends StatelessWidget {
  const RecipeDetailsTopBar({
    super.key,
    required this.onBack,
    required this.onMenuSelected,
    required this.isMenuDisabled,
    this.showSaveButton = false,
    this.onSave,
    this.onShare,
    this.collapsedTitle,
    this.collapsedTitleOpacity = 0.0,
  });

  final VoidCallback onBack;
  final ValueChanged<String> onMenuSelected;
  final bool isMenuDisabled;
  final bool showSaveButton;
  final VoidCallback? onSave;
  final VoidCallback? onShare;
  final String? collapsedTitle;
  final double collapsedTitleOpacity;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        _TopBarIconButton(
          tooltip: l10n.backButtonLabel,
          onTap: onBack,
          child: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: kRecipeDetailsPrimaryBlue,
          ),
        ),
        if (collapsedTitle != null && collapsedTitleOpacity > 0.01)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Opacity(
                opacity: collapsedTitleOpacity.clamp(0.0, 1.0),
                child: Text(
                  collapsedTitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: kRecipeDetailsPrimaryBlue,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          )
        else
          const Spacer(),
        if (showSaveButton) ...[
          if (onShare != null) ...[
            _TopBarIconButton(
              tooltip: l10n.shareActionLabel,
              onTap: onShare,
              child: const Icon(
                Icons.ios_share_rounded,
                size: 19,
                color: kRecipeDetailsPrimaryBlue,
              ),
            ),
            const SizedBox(width: 8),
          ],
          _TopBarIconButton(
            tooltip: l10n.saveTooltip,
            onTap: () {
              if (onSave != null) {
                showSaveConfirmationDialog(context, onSave: onSave!);
              }
            },
            child: const Icon(
              Icons.bookmark_outline_rounded,
              size: 21,
              color: kRecipeDetailsPrimaryBlue,
            ),
          ),
        ] else
          _TopBarButtonSurface(
            child: PopupMenuButton<String>(
              enabled: !isMenuDisabled,
              onSelected: isMenuDisabled ? null : onMenuSelected,
              color: Colors.white,
              elevation: 12,
              shadowColor: const Color(0x1F0F3559),
              surfaceTintColor: Colors.white,
              constraints: const BoxConstraints(minWidth: 236),
              menuPadding: const EdgeInsets.all(8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: kRecipeDetailsBorderColor),
              ),
              position: PopupMenuPosition.under,
              offset: const Offset(0, 8),
              tooltip: l10n.recipeActionsTooltip,
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 40,
                height: 40,
                child: Center(
                  child: Icon(
                    Icons.more_horiz_rounded,
                    size: 22,
                    color: isMenuDisabled
                        ? const Color(0xFF9BA8B7)
                        : kRecipeDetailsPrimaryBlue,
                  ),
                ),
              ),
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                height: 68,
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                value: 'share',
                child: _RecipeMenuItem(
                  icon: Icons.ios_share_rounded,
                  label: l10n.shareActionLabel,
                  subtitle: l10n.shareRecipeSubtitle,
                  iconColor: kRecipeDetailsPrimaryBlue,
                  textColor: Color(0xFF1B2A41),
                  backgroundColor: Color(0xFFF5F9FF),
                  borderColor: Color(0xFFDAE6F5),
                ),
              ),
              PopupMenuItem<String>(
                height: 68,
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                value: 'edit',
                child: _RecipeMenuItem(
                  icon: Icons.edit_outlined,
                  label: l10n.editActionLabel,
                  subtitle: l10n.updateRecipeSubtitle,
                  iconColor: kRecipeDetailsPrimaryBlue,
                  textColor: Color(0xFF1B2A41),
                  backgroundColor: Color(0xFFF5F9FF),
                  borderColor: Color(0xFFDAE6F5),
                ),
              ),
              PopupMenuItem<String>(
                height: 68,
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                value: 'delete',
                child: _RecipeMenuItem(
                  icon: Icons.delete_outline,
                  label: l10n.deleteActionLabel,
                  subtitle: l10n.removeRecipePermanentlySubtitle,
                  iconColor: Color(0xFFD14343),
                  textColor: Color(0xFFB83232),
                  backgroundColor: Color(0xFFFFF4F4),
                  borderColor: Color(0xFFF4D1D1),
                ),
              ),
            ],
          ),
          ),
      ],
    );
  }
}

class _TopBarButtonSurface extends StatelessWidget {
  const _TopBarButtonSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kRecipeDetailsBorderColor),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120F3559),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

class _TopBarIconButton extends StatelessWidget {
  const _TopBarIconButton({
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: _TopBarButtonSurface(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _RecipeMenuItem extends StatelessWidget {
  const _RecipeMenuItem({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.iconColor,
    required this.textColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color iconColor;
  final Color textColor;
  final Color backgroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF6D7E93),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: textColor.withValues(alpha: 0.7),
          ),
        ],
      ),
    );
  }
}
