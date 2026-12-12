import 'package:material_ui/material_ui.dart';

import '../../../../../core/widgets/skeleton.dart';

class RecipeDetailsSkeleton extends StatelessWidget {
  const RecipeDetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 120),
      child: SkeletonScope(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Skeleton(height: 40, width: 40, borderRadius: 14),
                Skeleton(height: 40, width: 40, borderRadius: 14),
              ],
            ),
            SizedBox(height: 16),
            Skeleton(height: 188, width: double.infinity, borderRadius: 20),
            SizedBox(height: 16),
            Skeleton(height: 28, width: 220, borderRadius: 8),
            SizedBox(height: 8),
            Skeleton(height: 26, width: 130, borderRadius: 999),
            SizedBox(height: 24),
            Skeleton(height: 48, width: double.infinity, borderRadius: 14),
            SizedBox(height: 16),
            _SkeletonIngredientRow(),
            SizedBox(height: 12),
            _SkeletonIngredientRow(),
            SizedBox(height: 12),
            _SkeletonIngredientRow(),
            SizedBox(height: 12),
            _SkeletonIngredientRow(),
          ],
        ),
      ),
    );
  }
}

class _SkeletonIngredientRow extends StatelessWidget {
  const _SkeletonIngredientRow();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Skeleton(height: 30, width: 30, borderRadius: 2),
        SizedBox(width: 10),
        Expanded(child: Skeleton(height: 20, borderRadius: 6)),
      ],
    );
  }
}
