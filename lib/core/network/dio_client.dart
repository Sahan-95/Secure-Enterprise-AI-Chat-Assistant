import 'package:dio/dio.dart';
import '../security/e2e_decryption_service.dart';
import '../security/jwe_encryption_service.dart';
import '../storage/auth_token_storage.dart';
import '../storage/client_key_pair_storage.dart';
import '../utils/constants/api_constants.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/logging_interceptor.dart';
import 'interceptors/response_decryption_interceptor.dart';
import 'interceptors/token_refresh_interceptor.dart';
import 'services/token_refresh_service.dart';

/// Configures the shared Dio instance used by all services.
///
/// The returned client has central interceptors for logging, error mapping and
/// response decryption, plus sensible default timeouts. All Retrofit services
/// should receive this client via dependency injection.
///
/// Interceptor order:
/// 1. [TokenRefreshInterceptor] — reactive safety net that catches 401
///    responses and refreshes **only** when the access token is actually
///    expired per `expires_at`. Under normal operation it is rarely
///    triggered, because [AuthInterceptor] already refreshes proactively
///    before the request goes out. When a refresh is warranted it delegates
///    to [TokenRefreshService] (which persists the new tokens + e2e key and
///    notifies [TokenRefreshNotifier] so the WebSocket can re-authenticate)
///    and retries queued requests.
/// 2. [AuthInterceptor] — attaches the Bearer token to every request and
///    proactively refreshes it when `expires_at` has passed, pausing
///    concurrent requests until the refresh completes.
/// 3. [ResponseDecryptionInterceptor] — decrypts `encrypted_payload` response
///    bodies using the stored e2e key so downstream interceptors and Retrofit
///    deserialization see plaintext JSON.
/// 4. [LoggingInterceptor] — logs the (now decrypted) request/response.
/// 5. [ErrorInterceptor] — maps Dio errors into domain exceptions.
Dio createDioClient(
  AuthTokenStorage tokenStorage,
  E2eDecryptionService decryptionService,
  ClientKeyPairStorage clientKeyPairStorage,
  JweEncryptionService jweEncryptionService,
  TokenRefreshNotifier refreshNotifier,
) {
  final refreshService = TokenRefreshService(
    tokenStorage: tokenStorage,
    clientKeyPairStorage: clientKeyPairStorage,
    jweEncryptionService: jweEncryptionService,
    refreshNotifier: refreshNotifier,
  );

  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: ApiConstants.connectTimeout,
      receiveTimeout: ApiConstants.receiveTimeout,
      sendTimeout: ApiConstants.sendTimeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  dio.interceptors.addAll([
    TokenRefreshInterceptor(
      dio: dio,
      refreshService: refreshService,
      tokenStorage: tokenStorage,
    ),
    AuthInterceptor(tokenStorage, refreshService),
    ResponseDecryptionInterceptor(tokenStorage, decryptionService),
    LoggingInterceptor(),
    ErrorInterceptor(),
  ]);

  return dio;
}
