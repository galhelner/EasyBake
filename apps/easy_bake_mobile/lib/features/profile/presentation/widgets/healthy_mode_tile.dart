import 'package:material_ui/material_ui.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

class HealthyModeTile extends StatelessWidget {
  const HealthyModeTile({
    super.key,
    required this.enabled,
    required this.onChanged,
  });

  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF6FAFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3ECF5)),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: enabled
                  ? const Color(0xFFE7F4EC)
                  : const Color(0xFFEAF3FA),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              enabled ? Icons.eco_rounded : Icons.eco_outlined,
              size: 20,
              color: enabled
                  ? const Color(0xFF2E6A48)
                  : const Color(0xFF5F7890),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.healthyModeTitle,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F3559),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.healthyModeSubtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF5D7489),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: enabled,
            onChanged: onChanged,
            activeThumbColor: const Color(0xFF2E4E69),
            activeTrackColor: const Color(0xFF2E4E69).withValues(alpha: 0.28),
            inactiveThumbColor: const Color(0xFF6B8196),
            inactiveTrackColor: const Color(0xFFE2EBF3),
          ),
        ],
      ),
    );
  }
}
