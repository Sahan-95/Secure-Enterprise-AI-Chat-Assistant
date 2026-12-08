import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/managers/auth_session_manager.dart';
import '../../../core/managers/service_locator.dart';
import '../../../core/utils/constants/app_assets.dart';
import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_strings.dart';
import '../../../core/utils/routes/app_routes.dart';

/// Initial screen shown when the app launches.
///
/// Checks whether the user already has a valid session and redirects to the
/// AI assistant (auto-login) or to the login screen. This keeps the login
/// screen from flashing on every cold start for an authenticated user.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthSessionManager _sessionManager = getIt<AuthSessionManager>();

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    // Give the user a brief moment to see the branding; this also avoids
    // jarring instant navigation on very fast devices.
    await Future<void>.delayed(const Duration(milliseconds: 800));

    if (!mounted) return;

    final isLoggedIn = await _sessionManager.isLoggedIn();

    if (!mounted) return;

    if (isLoggedIn) {
      context.go(
        AppRoutes.aiAssistantWithArgs(
          botId: AppStrings.defaultAssistantId,
          botName: AppStrings.defaultAssistantName,
          serviceId: AppStrings.defaultAssistantServiceId,
          welcomeMessage: AppStrings.defaultAssistantWelcomeMessage,
        ),
      );
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Image.asset(
          AppAssets.logo,
          width: 180,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
