import 'package:material_ui/material_ui.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

import 'recipe_details_timer_card.dart';

class RecipeDetailsInstructionList extends StatelessWidget {
  const RecipeDetailsInstructionList({
    super.key,
    required this.items,
    this.onAddInstructions,
  });

  final List<String> items;
  final VoidCallback? onAddInstructions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    if (items.isEmpty) {
      return _EmptyInstructionsCard(onAddInstructions: onAddInstructions);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RecipeDetailsTimerCard(instructions: items),
        Text(
          l10n.cookingStepsTitle,
          style: const TextStyle(
            color: Color(0xFF243954),
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 14),
        for (int i = 0; i < items.length; i++)
          _InstructionStepTile(
            stepNumber: i + 1,
            text: items[i],
            isLast: i == items.length - 1,
          ),
      ],
    );
  }
}

class _InstructionStepTile extends StatelessWidget {
  const _InstructionStepTile({
    required this.stepNumber,
    required this.text,
    required this.isLast,
  });

  final int stepNumber;
  final String text;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF8BB3D6),
                  border: Border.fromBorderSide(
                    BorderSide(color: Color(0xFF2B3D5A), width: 1.2),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$stepNumber',
                  style: const TextStyle(
                    color: Color(0xFF1F324A),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: 30,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  color: const Color(0xFFCBD7E6),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFCBD7E6)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x12000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                text,
                style: const TextStyle(
                  color: Color(0xFF2B3D5A),
                  fontSize: 15,
                  height: 1.45,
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

class _EmptyInstructionsCard extends StatelessWidget {
  const _EmptyInstructionsCard({this.onAddInstructions});

  final VoidCallback? onAddInstructions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.fromSTEB(24, 32, 24, 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCBD7E6)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2E4E69).withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFF6FAFF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDDEBFF)),
            ),
            child: const Center(
              child: Icon(
                Icons.format_list_numbered_rounded,
                size: 34,
                color: Color(0xFF8BB3D6),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.noInstructionsTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF17324B),
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          if (onAddInstructions != null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.noInstructionsSubtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF4E677D),
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAddInstructions,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(
                l10n.addInstructionsButtonLabel,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E4E69),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsetsDirectional.fromSTEB(24, 14, 24, 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
