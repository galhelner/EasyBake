import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

import '../../../../core/widgets/skeleton.dart';
import '../../../recipes/domain/models/recipe_model.dart';

class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key, required this.recipesAsync});

  final AsyncValue<List<RecipeModel>> recipesAsync;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsetsDirectional.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFDCE7F1)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF17324B).withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEAF3FA), Color(0xFFDDEBFF)],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              color: Color(0xFF2E4E69),
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: recipesAsync.when(
              data: (recipes) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.summaryCardSavedRecipes(recipes.length),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F3559),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l10n.summaryCardSubtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF5D7489),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              loading: () => const SkeletonScope(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(height: 18, width: 150, borderRadius: 6),
                    SizedBox(height: 6),
                    Skeleton(height: 13, width: 180, borderRadius: 6),
                  ],
                ),
              ),
              error: (_, stackTrace) => Text(
                l10n.summaryCardUnavailableMessage,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF5D7489),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
