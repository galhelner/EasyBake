import 'package:easy_bake_mobile/features/recipes/domain/models/ingredient_suggestion_model.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class RecipeIngredientSuggestionsCard extends StatelessWidget {
  const RecipeIngredientSuggestionsCard({
    super.key,
    required this.suggestions,
    required this.isLoading,
    required this.onSelect,
  });

  final List<IngredientSuggestionModel> suggestions;
  final bool isLoading;
  final ValueChanged<IngredientSuggestionModel> onSelect;

  @override
  Widget build(BuildContext context) {
    if (!isLoading && suggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: AlignmentDirectional.topStart,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFDDEBFF)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF17324B).withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: isLoading
              ? _SuggestionsLoadingState(label: l10n.searchingIngredients)
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 232),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    shrinkWrap: true,
                    itemCount: suggestions.length,
                    separatorBuilder: (context, index) => const Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: Color(0xFFF0F4F8),
                    ),
                    itemBuilder: (context, index) {
                      final suggestion = suggestions[index];
                      return _SuggestionRow(
                        suggestion: suggestion,
                        languageCode: languageCode,
                        onTap: () => onSelect(suggestion),
                      );
                    },
                  ),
                ),
        ),
      ),
    );
  }
}

class _SuggestionsLoadingState extends StatelessWidget {
  const _SuggestionsLoadingState({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.search_rounded,
                size: 16,
                color: Color(0xFF2E4E69),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2E4E69),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const _ShimmerLine(widthFactor: 0.72),
          const SizedBox(height: 8),
          const _ShimmerLine(widthFactor: 0.54),
        ],
      ),
    );
  }
}

class _ShimmerLine extends StatefulWidget {
  const _ShimmerLine({required this.widthFactor});

  final double widthFactor;

  @override
  State<_ShimmerLine> createState() => _ShimmerLineState();
}

class _ShimmerLineState extends State<_ShimmerLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1.0).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
      ),
      child: FractionallySizedBox(
        widthFactor: widget.widthFactor,
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          height: 12,
          decoration: BoxDecoration(
            color: const Color(0xFFDDEBFF),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.suggestion,
    required this.languageCode,
    required this.onTap,
  });

  final IngredientSuggestionModel suggestion;
  final String languageCode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primaryText = suggestion.localizedName(languageCode);
    final secondaryText = _secondaryLabel(primaryText);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        splashColor: const Color(0xFFDDEBFF).withValues(alpha: 0.45),
        highlightColor: const Color(0xFFF6FAFF),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 14, 10),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFF6FAFF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFDDEBFF)),
                ),
                child: const Icon(
                  Icons.restaurant_menu_rounded,
                  size: 16,
                  color: Color(0xFF2E4E69),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      primaryText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF17324B),
                      ),
                    ),
                    if (secondaryText != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        secondaryText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF2E4E69).withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.add_circle_outline_rounded,
                size: 18,
                color: Color(0xFF8BB3D6),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _secondaryLabel(String primaryText) {
    final other = languageCode == 'he' ? suggestion.name : suggestion.nameHe;
    if (other == null || other.isEmpty || other == primaryText) {
      return null;
    }
    return other;
  }
}
