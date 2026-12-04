import 'package:material_ui/material_ui.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

class ChatDisplayNameTile extends StatelessWidget {
  const ChatDisplayNameTile({
    super.key,
    required this.controller,
    required this.chatDisplayName,
    required this.isEditing,
    required this.isSaving,
    required this.onStartEditing,
    required this.onCancelEditing,
    required this.onSave,
  });

  final TextEditingController controller;
  final String? chatDisplayName;
  final bool isEditing;
  final bool isSaving;
  final VoidCallback onStartEditing;
  final VoidCallback onCancelEditing;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final trimmedName = chatDisplayName?.trim();
    final hasCustomChatName = trimmedName != null && trimmedName.isNotEmpty;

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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3FA),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.badge_outlined,
                  size: 20,
                  color: Color(0xFF2E4E69),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.chatDisplayNameLabel,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F3559),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.chatDisplayNameDescription,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF5D7489),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (!isEditing)
                _ActionIconButton(
                  icon: Icons.edit_rounded,
                  tooltip: l10n.editTooltip,
                  backgroundColor: const Color(0xFFEAF3FA),
                  iconColor: const Color(0xFF2E4E69),
                  onPressed: onStartEditing,
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ActionIconButton(
                      icon: Icons.close_rounded,
                      tooltip: l10n.cancelTooltip,
                      backgroundColor: const Color(0xFFF6EAE9),
                      iconColor: const Color(0xFF7A4340),
                      onPressed: isSaving ? null : onCancelEditing,
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E4E69),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: isSaving
                          ? const Center(
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.0,
                                  color: Colors.white,
                                ),
                              ),
                            )
                          : IconButton(
                              padding: EdgeInsets.zero,
                              onPressed: onSave,
                              icon: const Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                              tooltip: l10n.saveTooltip,
                            ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: isEditing
                ? TextField(
                    key: const ValueKey('editing'),
                    controller: controller,
                    maxLength: 50,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: l10n.enterChatDisplayNameHint,
                      hintStyle: const TextStyle(
                        color: Color(0xFF8A9CAF),
                        fontSize: 14,
                      ),
                      counterStyle: const TextStyle(
                        color: Color(0xFF7D90A5),
                        fontSize: 12,
                      ),
                      prefixIcon: const Icon(
                        Icons.person_outline_rounded,
                        color: Color(0xFF5F7890),
                        size: 20,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFFC9D9E8),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFFC9D9E8),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFF2E4E69),
                          width: 1.8,
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF0F3559),
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : Container(
                    key: const ValueKey('display'),
                    width: double.infinity,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFD7E3EF)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          hasCustomChatName
                              ? Icons.verified_user_rounded
                              : Icons.person_outline_rounded,
                          size: 16,
                          color: hasCustomChatName
                              ? const Color(0xFF2E6A48)
                              : const Color(0xFF67809A),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            hasCustomChatName
                                ? trimmedName
                                : l10n.usingFullProfileNameByDefaultMessage,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: hasCustomChatName
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: hasCustomChatName
                                  ? const Color(0xFF0F3559)
                                  : const Color(0xFF667D91),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ActionIconButton extends StatelessWidget {
  const _ActionIconButton({
    required this.icon,
    required this.tooltip,
    required this.backgroundColor,
    required this.iconColor,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        icon: Icon(icon, size: 18, color: iconColor),
        tooltip: tooltip,
      ),
    );
  }
}
