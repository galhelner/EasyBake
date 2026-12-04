import 'package:material_ui/material_ui.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

import '../../../../core/widgets/app_confirmation_dialog.dart';

class LogoutConfirmationDialog extends StatelessWidget {
  const LogoutConfirmationDialog({
    super.key,
    required this.onCancel,
    required this.onConfirm,
  });

  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AppConfirmationDialog(
      title: l10n.logoutTitle,
      message: l10n.logoutMessage,
      cancelLabel: l10n.cancelButtonLabel,
      confirmLabel: l10n.logoutButtonLabel,
      confirmColor: const Color(0xFFC44545),
      onCancel: onCancel,
      onConfirm: onConfirm,
    );
  }
}
