import 'package:material_ui/material_ui.dart';

import '../../../../../core/widgets/skeleton.dart';

class DashboardShoppingLoadingState extends StatelessWidget {
  const DashboardShoppingLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < 3; i++) ...[
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF6FAFF),
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(color: const Color(0xFFE1EAF4)),
            ),
            child: const SkeletonScope(
              child: Row(
                children: [
                  Skeleton(height: 20, width: 20, borderRadius: 6),
                  SizedBox(width: 12),
                  Expanded(
                    child: Skeleton(
                      height: 14,
                      width: double.infinity,
                      borderRadius: 6,
                    ),
                  ),
                  SizedBox(width: 16),
                  Skeleton(height: 18, width: 44, borderRadius: 9),
                ],
              ),
            ),
          ),
          if (i != 2) const SizedBox(height: 8),
        ],
      ],
    );
  }
}
