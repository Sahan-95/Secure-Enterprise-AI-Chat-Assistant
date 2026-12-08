/// Central route path definitions for the application.
///
/// All route paths are defined here so they can be referenced consistently
/// across the app without scattering string literals.
abstract final class AppRoutes {
  AppRoutes._();

  /// Splash / auth gate route. This is the app's entry point.
  static const String splash = '/';

  /// Login screen route.
  static const String login = '/login';

  /// Services list screen route.
  static const String services = '/services';

  /// Chat list screen route for a selected service.
  ///
  /// Use [chatListWithServiceId] to build the path with a service id.
  static const String chatList = '/chat-list';

  /// Builds the chat list path for the given [serviceId].
  static String chatListWithServiceId(String serviceId) =>
      '$chatList/$serviceId';

  /// AI assistant chat screen route.
  ///
  /// Use [aiAssistantWithArgs] to build the path with bot details.
  static const String aiAssistant = '/ai-assistant';

  /// Builds the AI assistant chat path for the given [botId] and [botName].
  ///
  /// The [welcomeMessage] is passed as a query parameter so the screen can
  /// render the first bot message without an extra network call.
  static String aiAssistantWithArgs({
    required String botId,
    required String botName,
    required String serviceId,
    String? welcomeMessage,
  }) {
    final encodedName = Uri.encodeComponent(botName);
    final welcome = welcomeMessage != null
        ? '&welcomeMessage=${Uri.encodeComponent(welcomeMessage)}'
        : '';
    return '$aiAssistant?botId=$botId&botName=$encodedName'
        '&serviceId=$serviceId$welcome';
  }
}
