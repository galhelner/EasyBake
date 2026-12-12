import 'package:material_ui/material_ui.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

import 'recipe_details_theme.dart';

class RecipeDetailsHero extends StatelessWidget {
  const RecipeDetailsHero({
    super.key,
    required this.title,
    required this.imageUrl,
    this.recipeBy,
  });

  final String title;
  final String? imageUrl;
  final String? recipeBy;

  Future<void> _openPhotoPreview(
    BuildContext context,
    String effectiveImageUrl,
    bool isNetworkImage,
  ) async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.88),
      builder: (dialogContext) {
        return GestureDetector(
          onTap: () => Navigator.of(dialogContext).pop(),
          child: Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(16),
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 3.5,
                    child: isNetworkImage
                        ? Image.network(
                            effectiveImageUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Image.asset(
                                'assets/default_recipe.jpg',
                                fit: BoxFit.contain,
                              );
                            },
                          )
                        : Image.asset(
                            effectiveImageUrl,
                            fit: BoxFit.contain,
                          ),
                  ),
                ),
                Positioned.directional(
                  textDirection: Directionality.of(context),
                  top: 8,
                  end: 8,
                  child: IconButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.55),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveImageUrl = (imageUrl != null && imageUrl!.trim().isNotEmpty)
        ? imageUrl!.trim()
        : 'assets/default_recipe.jpg';
    final isNetworkImage =
        effectiveImageUrl.startsWith('http://') ||
        effectiveImageUrl.startsWith('https://');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: GestureDetector(
        onTap: () =>
            _openPhotoPreview(context, effectiveImageUrl, isNetworkImage),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x180F3559),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (isNetworkImage)
                  Image.network(
                    effectiveImageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Image.asset(
                        'assets/default_recipe.jpg',
                        fit: BoxFit.cover,
                      );
                    },
                  )
                else
                  Image.asset(
                    effectiveImageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: const Color(0xFFE5ECF4),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.image_not_supported_outlined,
                          color: kRecipeDetailsPrimaryBlue,
                          size: 36,
                        ),
                      );
                    },
                  ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x180F172A),
                        Color(0x330F172A),
                        Color(0xC80F172A),
                      ],
                      stops: [0.0, 0.42, 1.0],
                    ),
                  ),
                ),
                Positioned.directional(
                  textDirection: Directionality.of(context),
                  start: 16,
                  end: 16,
                  bottom: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          height: 1.18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      if (recipeBy != null && recipeBy!.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _HeroAuthorRow(recipeBy: recipeBy!.trim()),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroAuthorRow extends StatelessWidget {
  const _HeroAuthorRow({required this.recipeBy});

  final String recipeBy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final normalizedAuthor = recipeBy.toLowerCase();
    final isAi =
        normalizedAuthor == 'ai chef' || normalizedAuthor == 'chef pierre';
    final displayAuthor = isAi ? l10n.aiChefPopupSubtitle : recipeBy;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.22),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.45),
              width: 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.center,
          child: isAi
              ? Image.asset(
                  kRecipeDetailsLogoAssetPath,
                  width: 20,
                  height: 20,
                  fit: BoxFit.cover,
                )
              : const Icon(
                  Icons.person_outline_rounded,
                  size: 13,
                  color: Colors.white,
                ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '${l10n.recipeAuthorLabel} $displayAuthor',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
