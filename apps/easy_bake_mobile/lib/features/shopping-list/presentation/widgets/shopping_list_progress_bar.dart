import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class ShoppingListProgressBar extends StatelessWidget {
  const ShoppingListProgressBar({
    super.key,
    required this.totalCount,
    required this.checkedCount,
  });

  final int totalCount;
  final int checkedCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final progress = totalCount > 0
        ? (checkedCount / totalCount).clamp(0.0, 1.0)
        : 0.0;
    final allChecked = totalCount > 0 && checkedCount == totalCount;
    final percentText = '${(progress * 100).round()}%';

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: allChecked
              ? const Color(0xFFCFE4D3)
              : const Color(0xFFE4EBF2),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF17324B).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.shoppingListProgressSummary(checkedCount, totalCount),
                  style: const TextStyle(
                    color: Color(0xFF2E4E69),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: allChecked
                      ? const Color(0xFFEAF4EC)
                      : const Color(0xFFEAF2FA),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  percentText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: allChecked
                        ? const Color(0xFF4A6852)
                        : const Color(0xFF2F5D7E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 7,
              color: const Color(0xFFEAF0F6),
              alignment: AlignmentDirectional.centerStart,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: progress),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return FractionallySizedBox(
                    widthFactor: value,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: allChecked
                            ? const Color(0xFF5F8E68)
                            : const Color(0xFF315C84),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
