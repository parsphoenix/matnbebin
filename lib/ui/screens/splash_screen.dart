import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../l10n/app_localizations.dart';
import '../theme/matnbebin_theme.dart';
import '../widgets/matnbebin_widgets.dart';

/// Initial splash screen initializing persistent settings and native capabilities.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final settings = await ref.read(appSettingsProvider.future);
    await ref.read(providerConfigsProvider.future);
    await ref.read(subtitleSessionProvider.notifier).controller.initialize();
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    if (settings.onboardingCompleted) {
      context.go(MatnbebinRouter.home);
    } else {
      context.go(MatnbebinRouter.onboarding);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MatnbebinLogo(size: 56),
            const SizedBox(height: 18),
            Text(
              l10n.appName,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    letterSpacing: -0.4,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.appTagline,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 120,
              child: LinearProgressIndicator(
                minHeight: 2,
                color: MatnbebinColors.orangeAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
