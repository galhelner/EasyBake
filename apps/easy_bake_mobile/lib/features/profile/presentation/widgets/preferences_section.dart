import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../domain/models/user_preferences.dart';
import '../providers/user_preferences_notifier.dart';
import 'chat_display_name_tile.dart';
import 'healthy_mode_tile.dart';
import 'language_selector_tile.dart';

class PreferencesSection extends ConsumerWidget {
  const PreferencesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(userPreferencesNotifierProvider);

    return _PreferencesSectionContent(preferences: preferences, ref: ref);
  }
}

class _PreferencesSectionContent extends StatefulWidget {
  final UserPreferences preferences;
  final WidgetRef ref;

  const _PreferencesSectionContent({
    required this.preferences,
    required this.ref,
  });

  @override
  State<_PreferencesSectionContent> createState() =>
      _PreferencesSectionContentState();
}

class _PreferencesSectionContentState extends State<_PreferencesSectionContent> {
  late TextEditingController _chatDisplayNameController;
  bool _isEditingChatNameActive = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final authState = widget.ref.read(authNotifierProvider);
    _chatDisplayNameController = TextEditingController(
      text: authState.displayName ?? '',
    );
  }

  @override
  void didUpdateWidget(covariant _PreferencesSectionContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    final authState = widget.ref.read(authNotifierProvider);
    final oldAuthState = oldWidget.ref.read(authNotifierProvider);
    if (authState.displayName != oldAuthState.displayName &&
        !_isEditingChatNameActive) {
      _chatDisplayNameController.text = authState.displayName ?? '';
    }
  }

  @override
  void dispose() {
    _chatDisplayNameController.dispose();
    super.dispose();
  }

  Future<void> _saveChatDisplayName() async {
    final newName = _chatDisplayNameController.text.trim();
    if (newName.isEmpty) {
      setState(() {
        _isEditingChatNameActive = false;
      });
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await widget.ref
          .read(userPreferencesNotifierProvider.notifier)
          .updateChatDisplayName(newName);
      if (!mounted) return;
      setState(() {
        _isEditingChatNameActive = false;
      });
    } catch (_) {
      // Keep editing so the user can retry.
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _startEditing() {
    setState(() {
      _isEditingChatNameActive = true;
    });
  }

  void _cancelEditing() {
    final authState = widget.ref.read(authNotifierProvider);
    _chatDisplayNameController.text = authState.displayName ?? '';
    setState(() {
      _isEditingChatNameActive = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final authState = widget.ref.watch(authNotifierProvider);

    return Container(
      padding: const EdgeInsetsDirectional.all(20),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEAF3FA), Color(0xFFDDEBFF)],
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  color: Color(0xFF2E4E69),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.preferencesSectionTitle,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F3559),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.customizeYourExperienceSubtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF5D7489),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          HealthyModeTile(
            enabled: widget.preferences.healthyModeEnabled,
            onChanged: (value) {
              widget.ref
                  .read(userPreferencesNotifierProvider.notifier)
                  .toggleHealthyMode(value);
            },
          ),
          const SizedBox(height: 12),
          ChatDisplayNameTile(
            controller: _chatDisplayNameController,
            chatDisplayName: authState.displayName,
            isEditing: _isEditingChatNameActive,
            isSaving: _isSaving,
            onStartEditing: _startEditing,
            onCancelEditing: _cancelEditing,
            onSave: _saveChatDisplayName,
          ),
          const SizedBox(height: 12),
          const LanguageSelectorTile(),
        ],
      ),
    );
  }
}
