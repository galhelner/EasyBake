import 'package:material_ui/material_ui.dart';

/// Shows a branded confirmation dialog and returns `true` if confirmed,
/// or `false` if cancelled or dismissed.
Future<bool> showAppConfirmationDialog(
  BuildContext context, {
  String? title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
  Color confirmColor = const Color(0xFF8BB3D6),
  bool barrierDismissible = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (dialogContext) => AppConfirmationDialog(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      confirmColor: confirmColor,
      onCancel: () => Navigator.of(dialogContext).pop(false),
      onConfirm: () => Navigator.of(dialogContext).pop(true),
    ),
  );

  return result ?? false;
}

/// Reusable branded confirmation dialog matching the app's modal style.
class AppConfirmationDialog extends StatelessWidget {
  const AppConfirmationDialog({
    super.key,
    this.title,
    this.message,
    this.content,
    required this.confirmLabel,
    this.cancelLabel,
    required this.onConfirm,
    required this.onCancel,
    this.onClose,
    this.confirmColor = const Color(0xFF8BB3D6),
    this.logoAssetPath = 'assets/app_logo.png',
  });

  final String? title;
  final String? message;
  final Widget? content;
  final String confirmLabel;
  final String? cancelLabel;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final VoidCallback? onClose;
  final Color confirmColor;
  final String logoAssetPath;

  static const _kPrimaryBlue = Color(0xFF2E4E69);

  @override
  Widget build(BuildContext context) {
    final textDirection = Directionality.of(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Center(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 280,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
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
                    logoAssetPath,
                    width: 56,
                    height: 56,
                    fit: BoxFit.contain,
                  ),
                  if (title != null && title!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      title!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _kPrimaryBlue,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                  if (message != null && message!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _kPrimaryBlue,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                  if (content != null) ...[
                    const SizedBox(height: 12),
                    content!,
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (cancelLabel != null) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: onCancel,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _kPrimaryBlue,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              side: const BorderSide(color: Color(0xFFD6E3F2)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                cancelLabel!,
                                maxLines: 1,
                                softWrap: false,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: ElevatedButton(
                          onPressed: onConfirm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: confirmColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              confirmLabel,
                              maxLines: 1,
                              softWrap: false,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned.directional(
              textDirection: textDirection,
              top: -4,
              end: -4,
              child: Material(
                color: Colors.transparent,
                child: IconButton(
                  splashRadius: 20,
                  padding: const EdgeInsets.all(6),
                  icon: const Icon(
                    Icons.close,
                    size: 20,
                    color: Color(0xFF6E8298),
                  ),
                  onPressed: onClose ?? onCancel,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
