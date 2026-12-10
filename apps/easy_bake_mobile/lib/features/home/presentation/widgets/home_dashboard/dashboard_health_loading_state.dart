import 'package:material_ui/material_ui.dart';

import '../../../../../core/widgets/skeleton.dart';

class DashboardHealthLoadingState extends StatelessWidget {
  const DashboardHealthLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 420;
        final chartSize = isWide ? 156.0 : 168.0;

        final chart = SkeletonScope(
          child: SizedBox(
            width: chartSize,
            height: chartSize,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: chartSize,
                  height: chartSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 16,
                    ),
                  ),
                ),
                const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Skeleton(height: 28, width: 48, borderRadius: 8),
                    SizedBox(height: 6),
                    Skeleton(height: 11, width: 64, borderRadius: 6),
                  ],
                ),
              ],
            ),
          ),
        );

        final legend = Column(
          children: [
            for (var i = 0; i < 3; i++) ...[
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6FAFF),
                  borderRadius: BorderRadius.circular(14.0),
                  border: Border.all(color: const Color(0xFFE1EAF4)),
                ),
                child: const SkeletonScope(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Skeleton(height: 10, width: 10, borderRadius: 5),
                          SizedBox(width: 8),
                          Skeleton(height: 13, width: 72, borderRadius: 6),
                          Spacer(),
                          Skeleton(height: 11, width: 48, borderRadius: 6),
                          SizedBox(width: 10),
                          Skeleton(height: 15, width: 32, borderRadius: 6),
                        ],
                      ),
                      SizedBox(height: 8),
                      Skeleton(
                        height: 5,
                        width: double.infinity,
                        borderRadius: 999,
                      ),
                    ],
                  ),
                ),
              ),
              if (i != 2) const SizedBox(height: 8),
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
}
