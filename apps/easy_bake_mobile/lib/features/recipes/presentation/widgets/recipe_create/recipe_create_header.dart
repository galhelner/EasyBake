import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class RecipeCreateHeader extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback? onSave;
  final bool isSaving;
  final Color primaryColor;
  final String logoAssetPath;
  final bool isEditMode;

  const RecipeCreateHeader({
    super.key,
    required this.onBack,
    this.onSave,
    this.isSaving = false,
    required this.primaryColor,
    required this.logoAssetPath,
    this.isEditMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final title = isEditMode
        ? l10n.createRecipeHeaderEditTitle
        : l10n.createRecipeHeaderCreateTitle;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDDE7F0)),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Image.asset(
            logoAssetPath,
            width: 32,
            height: 32,
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: primaryColor,
              fontSize: 19,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
        ),
        const SizedBox(width: 10),
        _HeaderSaveButton(
          onSave: isSaving ? null : onSave,
          isSaving: isSaving,
          primaryColor: primaryColor,
          label: l10n.saveButtonLabel,
        ),
        const SizedBox(width: 8),
        _HeaderCloseButton(
          onBack: onBack,
          primaryColor: primaryColor,
          tooltip: l10n.backButtonLabel,
        ),
      ],
    );
  }
}

class _HeaderSaveButton extends StatelessWidget {
  const _HeaderSaveButton({
    required this.onSave,
    required this.isSaving,
    required this.primaryColor,
    required this.label,
  });

  final VoidCallback? onSave;
  final bool isSaving;
  final Color primaryColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onSave != null && !isSaving;
    final bgColor = isSaving
        ? primaryColor.withValues(alpha: 0.6)
        : isEnabled
            ? primaryColor
            : primaryColor.withValues(alpha: 0.12);
    final fgColor = (isEnabled || isSaving)
        ? Colors.white
        : primaryColor.withValues(alpha: 0.38);

    return Tooltip(
      message: label,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: isEnabled ? onSave : null,
          child: Container(
            height: 40,
            padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 14, 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: isEnabled
                  ? [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.16),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSaving)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                else
                  Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: fgColor,
                  ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: fgColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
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

class _HeaderCloseButton extends StatelessWidget {
  const _HeaderCloseButton({
    required this.onBack,
    required this.primaryColor,
    required this.tooltip,
  });

  final VoidCallback onBack;
  final Color primaryColor;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onBack,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFDDE7F0)),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.close_rounded,
              size: 20,
              color: primaryColor,
            ),
          ),
        ),
      ),
    );
  }
}
