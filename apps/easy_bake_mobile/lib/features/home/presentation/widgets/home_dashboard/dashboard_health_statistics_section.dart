import 'dart:math' as math;

import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../recipes/domain/models/recipe_model.dart';
import 'dashboard_empty_dashboard_card.dart';
import 'dashboard_health_loading_state.dart';
import 'dashboard_health_pie_chart_painter.dart';
import 'dashboard_legend_row.dart';
import 'dashboard_types.dart';

class DashboardHealthStatisticsSection extends StatelessWidget {
  const DashboardHealthStatisticsSection({
    super.key,
    required this.l10n,
    required this.recipes,
    required this.isLoading,
  });

  final AppLocalizations l10n;
  final List<RecipeModel> recipes;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const DashboardHealthLoadingState();
    }

    final slices = _buildSlices(recipes);
    final total = recipes.length;

    if (total == 0) {
      return DashboardEmptyCard(
        icon: Icons.pie_chart_outline_rounded,
        title: l10n.dashboardNoHealthStatsTitle,
        subtitle: l10n.dashboardNoHealthStatsSubtitle,
      );
    }

    final avgScore = (recipes.fold<int>(0, (sum, r) => sum + r.healthScore) /
            total)
        .round();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 420;
        final chartSize = isWide ? 156.0 : 168.0;

        final chart = SizedBox(
          width: chartSize,
          height: chartSize,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(chartSize),
                painter: DashboardHealthPieChartPainter(
                  slices: slices,
                  strokeWidth: 16.0,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$avgScore',
                    style: const TextStyle(
                      color: Color(0xFF0F3559),
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.dashboardAvgScoreLabel,
                    style: TextStyle(
                      color: const Color(0xFF2E4E69).withValues(alpha: 0.72),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

        final legend = Column(
          children: [
            for (var i = 0; i < slices.length; i++) ...[
              DashboardLegendRow(slice: slices[i]),
              if (i != slices.length - 1) const SizedBox(height: 8),
            ],
          ],
        );

        if (isWide) {
          return Row(
            children: [
              chart,
              const SizedBox(width: 20),
              Expanded(child: legend),
            ],
          );
        }

        return Column(
          children: [
            chart,
            const SizedBox(height: 16),
            legend,
          ],
        );
      },
    );
  }

  List<DashboardHealthSlice> _buildSlices(List<RecipeModel> recipes) {
    final counts = <DashboardRecipeHealthCategory, int>{
      DashboardRecipeHealthCategory.healthy: 0,
      DashboardRecipeHealthCategory.average: 0,
      DashboardRecipeHealthCategory.unhealthy: 0,
    };

    for (final recipe in recipes) {
      final category = dashboardCategoryForScore(recipe.healthScore);
      counts[category] = (counts[category] ?? 0) + 1;
    }

    final entries = [
      DashboardHealthSlice(
        category: DashboardRecipeHealthCategory.healthy,
        label: l10n.healthyBadgeLabel,
        count: counts[DashboardRecipeHealthCategory.healthy] ?? 0,
        color: const Color(0xFF34C759),
      ),
      DashboardHealthSlice(
        category: DashboardRecipeHealthCategory.average,
        label: l10n.averageBadgeLabel,
        count: counts[DashboardRecipeHealthCategory.average] ?? 0,
        color: const Color(0xFFF5B52E),
      ),
      DashboardHealthSlice(
        category: DashboardRecipeHealthCategory.unhealthy,
        label: l10n.unhealthyBadgeLabel,
        count: counts[DashboardRecipeHealthCategory.unhealthy] ?? 0,
        color: const Color(0xFFFF6B6B),
      ),
    ];

    final total = math.max(1, recipes.length);
    return entries
        .map(
          (slice) => slice.copyWith(
            percent: (slice.count / total) * 100,
          ),
        )
        .toList(growable: false);
  }
}
