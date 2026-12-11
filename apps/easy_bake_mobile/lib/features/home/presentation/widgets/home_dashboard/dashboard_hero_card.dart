import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class DashboardHeroCard extends StatelessWidget {
  const DashboardHeroCard({
    super.key,
    required this.displayName,
    required this.recipeCount,
    required this.averageHealthScore,
    required this.remainingShoppingCount,
    this.showHealthStat = true,
    this.onRecipesTap,
    this.onShoppingTap,
  });

  final String displayName;
  final int recipeCount;
  final int? averageHealthScore;
  final int remainingShoppingCount;
  final bool showHealthStat;
  final VoidCallback? onRecipesTap;
  final VoidCallback? onShoppingTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final greeting = _timeGreeting(l10n);

    return Container(
      padding: const EdgeInsetsDirectional.all(20.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.0),
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFEAF3FC)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        border: Border.all(color: const Color(0xFFD5E4F2)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F3559).withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                'assets/app_logo_full.png',
                height: 44,
                fit: BoxFit.contain,
                alignment: AlignmentDirectional.centerStart,
              ),
              _GreetingPill(
                icon: greeting.icon,
                label: greeting.label,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            l10n.welcomeUser(displayName),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF0F3559),
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.15,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.dashboardHeroSubtitle,
            style: TextStyle(
              color: const Color(0xFF2E4E69).withValues(alpha: 0.78),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _HeroMetricTile(
                  icon: Icons.menu_book_rounded,
                  value: '$recipeCount',
                  label: l10n.dashboardStatRecipes,
                  accentColor: const Color(0xFF2F5D7E),
                  onTap: onRecipesTap,
                ),
              ),
              if (showHealthStat) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _HeroMetricTile(
                    icon: Icons.favorite_rounded,
                    value: averageHealthScore != null
                        ? '$averageHealthScore'
                        : '—',
                    label: l10n.dashboardStatAvgHealth,
                    accentColor: _healthMetricColor(averageHealthScore),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              Expanded(
                child: _HeroMetricTile(
                  icon: Icons.shopping_bag_rounded,
                  value: '$remainingShoppingCount',
                  label: l10n.dashboardStatToBuy,
                  accentColor: const Color(0xFF315C84),
                  onTap: onShoppingTap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  ({String label, IconData icon}) _timeGreeting(AppLocalizations l10n) {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return (
        label: l10n.dashboardGreetingMorning,
        icon: Icons.wb_sunny_rounded,
      );
    }
    if (hour >= 12 && hour < 15) {
      return (
        label: l10n.dashboardGreetingAfternoon,
        icon: Icons.light_mode_rounded,
      );
    }
    if (hour >= 15 && hour < 18) {
      return (
        label: l10n.dashboardGreetingLateAfternoon,
        icon: Icons.wb_twilight_rounded,
      );
    }
    return (
      label: l10n.dashboardGreetingEvening,
      icon: Icons.nights_stay_rounded,
    );
  }

  Color _healthMetricColor(int? score) {
    if (score == null) {
      return const Color(0xFF8BB3D6);
    }
    if (score >= 70) {
      return const Color(0xFF34C759);
    }
    if (score >= 40) {
      return const Color(0xFFF5B52E);
    }
    return const Color(0xFFFF6B6B);
  }
}

class _GreetingPill extends StatelessWidget {
  const _GreetingPill({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFDDEBFF).withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: const Color(0xFF2F5D7E),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF2F5D7E),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetricTile extends StatelessWidget {
  const _HeroMetricTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.accentColor,
    this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(16.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.0),
        child: Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 10,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(
              color: const Color(0xFFDCE7F1),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 15, color: accentColor),
                  const SizedBox(width: 5),
                  Text(
                    value,
                    style: const TextStyle(
                      color: Color(0xFF0F3559),
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: const Color(0xFF2E4E69).withValues(alpha: 0.78),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
