import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/entities/app_settings.dart';
import '../domain/entities/enums.dart';
import '../l10n/app_localizations.dart';
import '../ui/theme/matnbebin_theme.dart';
import 'providers.dart';
import 'router.dart';

/// Root Matnbebin application widget configuring Theme (Dark/Light/Auto),
/// Localization (EN/FA with automatic RTL/LTR), and GoRouter.
class MatnbebinApp extends ConsumerStatefulWidget {
  const MatnbebinApp({super.key, this.initialRoute});

  final String? initialRoute;

  @override
  ConsumerState<MatnbebinApp> createState() => _MatnbebinAppState();
}

class _MatnbebinAppState extends ConsumerState<MatnbebinApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = MatnbebinRouter.create(
      initialLocation: widget.initialRoute ?? MatnbebinRouter.splash,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(appSettingsProvider);
    final settings = settingsAsync.value ?? AppSettings.defaults();

    final systemLocale = WidgetsBinding.instance.platformDispatcher.locale;
    final activeLocale = resolveAppLocale(settings.uiLanguage, systemLocale);

    final themeMode = switch (settings.themePreference) {
      AppThemePreference.dark => ThemeMode.dark,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.auto => ThemeMode.system,
    };

    return MaterialApp.router(
      title: 'Matnbebin',
      debugShowCheckedModeBanner: false,
      theme: MatnbebinTheme.light(),
      darkTheme: MatnbebinTheme.dark(),
      themeMode: themeMode,
      locale: activeLocale,
      supportedLocales: const [
        Locale('en'),
        Locale('fa'),
      ],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: _router,
    );
  }
}
