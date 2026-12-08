import 'package:flutter/material.dart';
import 'core/managers/service_locator.dart';
import 'core/storage/app_installation_storage.dart';
import 'core/storage/auth_token_storage.dart';
import 'core/storage/auth_user_storage.dart';
import 'core/storage/chatbot_storage.dart';
import 'core/storage/client_key_pair_storage.dart';
import 'core/storage/server_public_key_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/routes/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupLocator();
  await _ensureFreshInstallCleared();
  runApp(const MyApp());
}

/// On a fresh install, [SharedPreferences] is empty but the OS may have
/// retained encrypted secure-storage data from a previous install. This
/// wipes any stale tokens/keys/cache so the user starts the login flow
/// clean. Every piece of secure-storage-backed state that should not
/// survive an uninstall is listed here.
Future<void> _ensureFreshInstallCleared() async {
  final installationStorage = getIt<AppInstallationStorage>();

  if (installationStorage.isFreshInstall) {
    await Future.wait([
      getIt<AuthTokenStorage>().clearTokens(),
      getIt<AuthUserStorage>().clearUser(),
      getIt<ClientKeyPairStorage>().clear(),
      getIt<ServerPublicKeyStorage>().clear(),
      getIt<ChatbotStorage>().clear(),
    ]);
  }

  await installationStorage.markInstalled();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'IAMISMO Mobile App',
      theme: AppTheme.lightTheme,
      routerConfig: appRouter,
    );
  }
}
