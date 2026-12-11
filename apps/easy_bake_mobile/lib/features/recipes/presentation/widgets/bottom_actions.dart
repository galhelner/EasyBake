import 'package:material_ui/material_ui.dart';

import 'ai_chef_chat_button.dart';

class BottomActions extends StatelessWidget {
  final VoidCallback? onAiCreate;

  const BottomActions({super.key, this.onAiCreate});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: MediaQuery.of(context).size.width - 40,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          AiChefChatButton(onTap: onAiCreate),
        ],
      ),
    );
  }
}
