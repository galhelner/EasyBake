import 'package:easy_bake_mobile/core/widgets/formatted_message_text.dart';
import 'package:material_ui/material_ui.dart';

/// Renders a formatted message in the AI Chef chat window.
class AiChefMessageText extends StatelessWidget {
  const AiChefMessageText(
    this.text, {
    this.color = const Color(0xFF17324B),
    super.key,
  });

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FormattedMessageText(
      text,
      color: color,
      fontSize: 14.0,
      height: 1.45,
    );
  }
}
