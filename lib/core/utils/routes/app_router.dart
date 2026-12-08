import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../presentation/screens/ai_assistant/ai_assistant_screen.dart';
import '../../../presentation/screens/chat_list/chat_list_screen.dart';
import '../../../presentation/screens/login/login_screen.dart';
import '../../../presentation/screens/splash/splash_screen.dart';
// import '../../../presentation/screens/services/services_screen.dart';
import 'app_routes.dart';

/// Global navigator key used by [appRouter] for navigation contexts that
/// sit outside the widget tree (e.g., BLoC listeners).
final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

/// The central application router.
///
/// All navigation should go through this router. Prefer using
/// `context.goNamed(...)` / `context.go(...)` from the UI, and
/// `appRouter.go(...)` / `appRouter.goNamed(...)` from code that does not
/// have access to a [BuildContext].
final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      name: AppRoutes.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      name: AppRoutes.login,
      builder: (context, state) => const LoginScreen(),
    ),
    // GoRoute(
    //   path: AppRoutes.services,
    //   name: AppRoutes.services,
    //   builder: (context, state) => const ServicesScreen(),
    // ),
    GoRoute(
      path: '${AppRoutes.chatList}/:serviceId',
      name: AppRoutes.chatList,
      builder: (context, state) {
        final serviceId = state.pathParameters['serviceId'] ?? '';
        return ChatListScreen(serviceId: serviceId);
      },
    ),
    GoRoute(
      path: AppRoutes.aiAssistant,
      name: AppRoutes.aiAssistant,
      builder: (context, state) {
        final query = state.uri.queryParameters;
        return AiAssistantScreen(
          botId: query['botId'] ?? '',
          botName: query['botName'] ?? '',
          serviceId: query['serviceId'] ?? '',
          welcomeMessage: query['welcomeMessage'],
        );
      },
    ),
  ],
);
