import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'core/services/notification_service.dart';
import 'core/localization/app_locale_controller.dart';
import 'features/auth/presentation/pages/auth_page.dart';
import 'features/auth/presentation/providers/auth_notifier.dart';
import 'features/home/presentation/pages/home_tabs_page.dart';
import 'features/profile/presentation/providers/user_preferences_notifier.dart';

Future<void> main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  /// Initialize notifications ONCE at app startup to prevent iOS apsd conflicts.
  /// This ensures the notification plugin is set up once globally, not per-widget.
  await NotificationService().initialize();
  await restoreAppLocaleFromStorage();
  final packageInfo = await PackageInfo.fromPlatform();
  final appVersion = packageInfo.version.isNotEmpty
      ? packageInfo.version
      : '1.0.0';

  final container = ProviderContainer();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: MyApp(appVersion: appVersion),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.appVersion = '1.0.0'});

  final String appVersion;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale?>(
      valueListenable: appLocaleNotifier,
      builder: (context, locale, _) {
        return MaterialApp(
          title: 'EasyBake',
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: const Color(0xFF8BB3D6),
            brightness: Brightness.light,
            typography: Typography.material2021(),
          ),
          home: AppBootstrapPage(appVersion: appVersion),
        );
      },
    );
  }
}

class AppBootstrapPage extends ConsumerStatefulWidget {
  const AppBootstrapPage({super.key, required this.appVersion});

  final String appVersion;

  @override
  ConsumerState<AppBootstrapPage> createState() => _AppBootstrapPageState();
}

class _AppBootstrapPageState extends ConsumerState<AppBootstrapPage>
    with SingleTickerProviderStateMixin {
  static const _splashDuration = Duration(milliseconds: 2400);
  static const _logoAsset = 'assets/app_logo.png';
  late final AnimationController _controller;
  bool _showSplash = true;
  bool _isBootstrapped = false;

  Future<void> _bootstrapAuthState() async {
    await ref.read(authNotifierProvider.notifier).restoreFromStorage();
    await ref
        .read(userPreferencesNotifierProvider.notifier)
        .restoreFromStorage();
    if (!mounted) {
      return;
    }
    setState(() {
      _isBootstrapped = true;
    });
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _bootstrapAuthState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      FlutterNativeSplash.remove();
      await precacheImage(const AssetImage(_logoAsset), context);
      if (!mounted) {
        return;
      }
      _controller.forward();
    });

    Future<void>.delayed(_splashDuration, () {
      if (!mounted) {
        return;
      }

      setState(() {
        _showSplash = false;
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = ref.watch(authNotifierProvider).isAuthenticated;

    if (_showSplash || !_isBootstrapped) {
      return _AnimatedSplash(
        animation: _controller,
        logoAsset: _logoAsset,
        appVersion: widget.appVersion,
      );
    }

    return isAuthenticated ? const HomeTabsPage() : const AuthPage();
  }
}

class _AnimatedSplash extends StatelessWidget {
  const _AnimatedSplash({
    required this.animation,
    required this.logoAsset,
    required this.appVersion,
  });

  final Animation<double> animation;
  final String logoAsset;
  final String appVersion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final logoScale = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutBack,
    );

    final logoOpacity = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
    );

    final textOpacity = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.45, 1.0, curve: Curves.easeIn),
    );

    final textSlide =
        Tween<Offset>(begin: const Offset(0, 0.35), end: Offset.zero).animate(
          CurvedAnimation(
            parent: animation,
            curve: const Interval(0.45, 1.0, curve: Curves.easeOutCubic),
          ),
        );

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF6FAFF), Color(0xFFDDEBFF)],
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FadeTransition(
                      opacity: logoOpacity,
                      child: ScaleTransition(
                        scale: logoScale,
                        child: Image.asset(
                          logoAsset,
                          width: 120,
                          height: 120,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    FadeTransition(
                      opacity: textOpacity,
                      child: SlideTransition(
                        position: textSlide,
                        child: const Directionality(
                          textDirection: TextDirection.ltr,
                          child: Column(
                            children: [
                              Text(
                                'EasyBake',
                                style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                  color: Color(0xFF0F3559),
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'The brain behind your best meals.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF315C84),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned.directional(
                textDirection: Directionality.of(context),
                start: 0,
                end: 0,
                bottom: 24,
                child: FadeTransition(
                  opacity: textOpacity,
                  child: Center(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        l10n.appVersionLabel(appVersion),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.4,
                          color: Color(0xFF315C84),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
