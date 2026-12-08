abstract final class ApiConstants {
  ApiConstants._();

  /// Default base URL used for the shared [Dio] instance. Auth endpoints use
  /// this directly. Other services can override their base URL via the
  /// `baseUrl` parameter of their Retrofit factory (see [chatbotsBaseUrl]).
//   static const String baseUrl = 'https://qa.api.dash.iamismo.qualitapps.com';
  static const String baseUrl = 'http://localhost:8000';

  /// Base URL for the chatbot backend (separate service from auth).
//   static const String chatbotsBaseUrl = 'https://qa.chat.dash.iamismo.qualitapps.com';
  static const String chatbotsBaseUrl = 'http://localhost:8001';

  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  // Auth endpoints
  static const String requestLoginOtp = '/auth/request-login-otp';
  static const String verifyLoginOtp = '/auth/verify-login-otp';
  static const String serverPublicKey = '/auth/public-key';
  static const String refreshToken = '/auth/refresh';

  // Chatbot endpoints
  static const String chatbots = '/chatbots/';
  static const String chatbotSessions = '/chatbots/{chatbot_id}/sessions';
  static const String chatbotSessionMessages =
      '/chatbots/{chatbot_id}/sessions/{session_id}/messages';
  static const String chatbotTokenStatus =
      '/chatbots/{chatbot_id}/token-status';

  // WebSocket endpoints
  static const String chatPath = '/ws/chat';
}
