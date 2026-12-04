import 'package:material_ui/material_ui.dart';
import 'package:easy_bake_mobile/core/localization/app_locale_controller.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

enum LanguageChoice { system, english, hebrew }

class LanguageSelectorTile extends StatelessWidget {
  const LanguageSelectorTile({super.key});

  void _setLanguageChoice(LanguageChoice choice) {
    if (choice == LanguageChoice.system) {
      setAppLocale(null);
      return;
    }

    if (choice == LanguageChoice.english) {
      setAppLocale(const Locale('en'));
      return;
    }

    setAppLocale(const Locale('he'));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsetsDirectional.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF6FAFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3ECF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3FA),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.language_rounded,
                  color: Color(0xFF2E4E69),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.languageSectionTitle,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F3559),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.customizeYourExperienceSubtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF5D7489),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder<Locale?>(
            valueListenable: appLocaleNotifier,
            builder: (context, locale, _) {
              final selectedChoice = locale == null
                  ? LanguageChoice.system
                  : locale.languageCode == 'he'
                      ? LanguageChoice.hebrew
                      : LanguageChoice.english;

              return Container(
                padding: const EdgeInsetsDirectional.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7EFF7),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: const Color(0xFFD7E3EF)),
                ),
                child: Row(
                  children: [
                    _LanguageSegment(
                      label: l10n.languageSystemDefaultLabel,
                      isSelected: selectedChoice == LanguageChoice.system,
                      onTap: () => _setLanguageChoice(LanguageChoice.system),
                    ),
                    const SizedBox(width: 4),
                    _LanguageSegment(
                      label: l10n.languageEnglishLabel,
                      isSelected: selectedChoice == LanguageChoice.english,
                      onTap: () => _setLanguageChoice(LanguageChoice.english),
                    ),
                    const SizedBox(width: 4),
                    _LanguageSegment(
                      label: l10n.languageHebrewLabel,
                      isSelected: selectedChoice == LanguageChoice.hebrew,
                      onTap: () => _setLanguageChoice(LanguageChoice.hebrew),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LanguageSegment extends StatelessWidget {
  const _LanguageSegment({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 8,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFF17324B).withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected
                    ? const Color(0xFF0F3559)
                    : const Color(0xFF5D7489),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
