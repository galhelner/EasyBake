import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

import '../../../auth/presentation/pages/auth_page.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../../recipes/presentation/providers/recipe_providers.dart';
import '../widgets/logout_confirmation_dialog.dart';
import '../widgets/preferences_section.dart';
import '../widgets/profile_backdrop.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_logout_button.dart';
import '../widgets/summary_card.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => LogoutConfirmationDialog(
        onCancel: () => Navigator.of(dialogContext).pop(false),
        onConfirm: () => Navigator.of(dialogContext).pop(true),
      ),
    );

    if (shouldLogout == true) {
      ref.read(authNotifierProvider.notifier).clear();
      if (!context.mounted) {
        return;
      }

      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AuthPage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final authState = ref.watch(authNotifierProvider);
    final recipesAsync = ref.watch(recipesListProvider);
    final fullName = authState.fullName?.trim();
    final userName = (fullName != null && fullName.isNotEmpty)
        ? fullName
        : l10n.easyBakeUserFallback;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F7FB),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => FocusScope.of(context).unfocus(),
          child: Stack(
            children: [
              const ProfileBackdrop(),
              SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProfileHeader(
                      userName: userName,
                      email: authState.email,
                    ),
                    const SizedBox(height: 16),
                    SummaryCard(recipesAsync: recipesAsync),
                    const SizedBox(height: 16),
                    const PreferencesSection(),
                    const SizedBox(height: 20),
                    ProfileLogoutButton(
                      onPressed: () => _confirmLogout(context, ref),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
