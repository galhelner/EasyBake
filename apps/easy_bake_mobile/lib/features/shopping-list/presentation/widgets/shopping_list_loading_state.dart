import 'package:easy_bake_mobile/core/widgets/skeleton.dart';
import 'package:material_ui/material_ui.dart';

class ShoppingListLoadingState extends StatelessWidget {
  const ShoppingListLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE4EBF2)),
          ),
          child: const SkeletonScope(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Skeleton(height: 14, width: 140, borderRadius: 6),
                    Skeleton(height: 22, width: 44, borderRadius: 12),
                  ],
                ),
                SizedBox(height: 10),
                Skeleton(height: 7, borderRadius: 999),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < 5; i++) ...[
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2EBF3)),
            ),
            child: const SkeletonScope(
              child: Row(
                children: [
                  Skeleton(height: 24, width: 24, borderRadius: 8),
                  SizedBox(width: 12),
                  Skeleton(height: 40, width: 40, borderRadius: 12),
                  SizedBox(width: 12),
                  Expanded(
                    child: Skeleton(height: 16, borderRadius: 6),
                  ),
                  SizedBox(width: 16),
                  Skeleton(height: 24, width: 52, borderRadius: 10),
                ],
              ),
            ),
          ),
          if (i != 4) const SizedBox(height: 8),
        ],
      ],
    );
  }
}
