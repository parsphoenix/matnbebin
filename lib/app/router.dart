import 'package:go_router/go_router.dart';

import '../ui/screens/about_screen.dart';
import '../ui/screens/ai_settings_screen.dart';
import '../ui/screens/error_recovery_screen.dart';
import '../ui/screens/general_settings_screen.dart';
import '../ui/screens/help_support_screen.dart';
import '../ui/screens/home_screen.dart';
import '../ui/screens/language_settings_screen.dart';
import '../ui/screens/onboarding_screen.dart';
import '../ui/screens/permissions_compatibility_screen.dart';
import '../ui/screens/privacy_settings_screen.dart';
import '../ui/screens/processing_status_screen.dart';
import '../ui/screens/provider_management_screen.dart';
import '../ui/screens/splash_screen.dart';
import '../ui/screens/subtitle_appearance_screen.dart';
import '../ui/screens/transcript_history_screen.dart';

/// Declarative GoRouter tree exposing all 15 Matnbebin screens.
class MatnbebinRouter {
  MatnbebinRouter._();

  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const home = '/home';
  static const appearance = '/appearance';
  static const languages = '/languages';
  static const aiSettings = '/ai';
  static const providers = '/providers';
  static const compatibility = '/compatibility';
  static const status = '/status';
  static const privacy = '/privacy';
  static const history = '/history';
  static const help = '/help';
  static const settings = '/settings';
  static const about = '/about';
  static const errors = '/errors';

  static GoRouter create({String initialLocation = splash}) {
    return GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: splash,
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: onboarding,
          builder: (context, state) => const OnboardingScreen(),
        ),
        GoRoute(
          path: home,
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: appearance,
          builder: (context, state) => const SubtitleAppearanceScreen(),
        ),
        GoRoute(
          path: languages,
          builder: (context, state) => const LanguageSettingsScreen(),
        ),
        GoRoute(
          path: aiSettings,
          builder: (context, state) => const AiSettingsScreen(),
        ),
        GoRoute(
          path: providers,
          builder: (context, state) => const ProviderManagementScreen(),
        ),
        GoRoute(
          path: compatibility,
          builder: (context, state) => const PermissionsCompatibilityScreen(),
        ),
        GoRoute(
          path: status,
          builder: (context, state) => const ProcessingStatusScreen(),
        ),
        GoRoute(
          path: privacy,
          builder: (context, state) => const PrivacySettingsScreen(),
        ),
        GoRoute(
          path: history,
          builder: (context, state) => const TranscriptHistoryScreen(),
        ),
        GoRoute(
          path: help,
          builder: (context, state) => const HelpSupportScreen(),
        ),
        GoRoute(
          path: settings,
          builder: (context, state) => const GeneralSettingsScreen(),
        ),
        GoRoute(
          path: about,
          builder: (context, state) => const AboutScreen(),
        ),
        GoRoute(
          path: errors,
          builder: (context, state) => const ErrorRecoveryScreen(),
        ),
      ],
    );
  }
}
